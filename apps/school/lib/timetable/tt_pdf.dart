// Printing a timetable: a PDF made on the device (so it works offline), A4 or A3, sideways or upright, in colour or plain. The paper has the same look as
// the screen: the times with the number of the lesson along the top, a band for each day with a quieter band for each grade under it, a row for each
// class with its name at the left and its lessons as softly coloured boxes with a line of the subject's colour at the left edge, a clear line between the
// names and the lessons, and a small head with the school, the term, the view and the date.
//
// The table FILLS the paper: it takes the full width and height inside the margins, columns and rows stretch and the type grows to match. A view that is
// too tall for one page breaks only between days, then between grades (never inside a class's day unless one class's rows alone would not fit), and
// every page has the head row again. Which days share a page is a choice (all, or 1, 2, 3 on a page).

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/days.dart' show dayNames;
import '../screens/office_a_common.dart' show hm;
import '../ui/kit.dart';
import '../ui/pdf_preview.dart';
import 'tt_arrange.dart';
import 'tt_sheet.dart';
import 'tt_data.dart';
import 'tt_filter.dart';
import 'tt_grid.dart' show TtMetrics, cellLines, lessonEdge, lessonTints;
import 'tt_views.dart';

/// One printed section: a table on its own page (or pages).
class TtSection {
  const TtSection(this.title, this.layout, this.kind, {this.sheet, this.ref, this.day = 0});
  final String title;
  final TtLayout layout;
  final TtViewKind kind;

  /// Null prints the whole-week table of the view; else one of the sheets (class, teacher, subject, poster by day).
  final SheetKind? sheet;

  /// The class, teacher or subject the sheet is of.
  final String? ref;

  /// For a poster: 0 every day, else the weekday.
  final int day;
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
          .replaceAll('·', '-')
          .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

PdfColor _pdf(Color c) => PdfColor(c.r, c.g, c.b);

pw.Widget _text(String t, double size, {bool bold = false, PdfColor? color, int? maxLines, pw.TextAlign? align, bool wrap = true}) {
  final w = pw.Text(
    _latin(t),
    maxLines: maxLines,
    softWrap: wrap,
    textAlign: align,
    style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : null, renderingMode: bold ? _strokes : null, color: color ?? PdfColors.black, lineSpacing: 0),
  );
  return bold ? _Bold(w) : w;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Pages

/// A line of a page, with how tall it is.
class PageLine {
  PageLine(this.line, {this.again = false});
  final TtLine line;

  /// A band put at the top of a page again because its classes go on there.
  final bool again;
}

/// What the lines of one day (and of one grade inside it) weigh: a class row is 1, a day band and a grade band less.
double _weight(Iterable<TtLine> lines) => lines.fold<double>(0, (a, l) => a + (l.kind == TtLineKind.row ? 1 : (l.kind == TtLineKind.day ? 0.55 : 0.42)));

/// Splits the lines of a view into pages: [perPage] days to a page (0: all), and where that is too tall for [capacity] (rows that can be read),
/// between days, then between grades, then between rows, with the bands put on top again.
List<List<PageLine>> paginate(List<TtLine> lines, {required double capacity, int perPage = 0, required bool banded}) {
  if (lines.isEmpty) return const [];
  if (!banded) {
    final rows = lines;
    final n = perPage <= 0 ? rows.length : perPage;
    final per = math.max(1, math.min(n, capacity.floor()));
    return [
      for (var i = 0; i < rows.length; i += per) [for (final l in rows.sublist(i, math.min(rows.length, i + per))) PageLine(l)],
    ];
  }
  // days: each starts at a day band
  final days = <List<TtLine>>[];
  for (final l in lines) {
    if (l.kind == TtLineKind.day || days.isEmpty) days.add([]);
    days.last.add(l);
  }
  final pages = <List<PageLine>>[];
  List<PageLine> plain(Iterable<TtLine> x) => [for (final l in x) PageLine(l)];
  final chunks = <List<List<TtLine>>>[];
  if (perPage <= 0) {
    chunks.add(days);
  } else {
    for (var i = 0; i < days.length; i += perPage) {
      chunks.add(days.sublist(i, math.min(days.length, i + perPage)));
    }
  }
  for (final chunk in chunks) {
    final all = [for (final d in chunk) ...d];
    if (_weight(all) <= capacity) {
      pages.add(plain(all));
      continue;
    }
    // several days that are too tall together: as many days to a page as fit, shared out evenly
    if (chunk.length > 1) {
      var count = 0;
      var run = 0.0;
      for (final d in chunk) {
        final w = _weight(d);
        if (run + w > capacity && run > 0) {
          count++;
          run = 0;
        }
        run += w;
      }
      count++;
      final each = (chunk.length / count).ceil();
      final groups = [for (var i = 0; i < chunk.length; i += each) chunk.sublist(i, math.min(chunk.length, i + each))];
      if (groups.every((g) => _weight([for (final d in g) ...d]) <= capacity)) {
        for (final g in groups) {
          pages.add(plain([for (final d in g) ...d]));
        }
        continue;
      }
    }
    for (final d in chunk) {
      if (_weight(d) <= capacity) {
        pages.add(plain(d));
        continue;
      }
      // one day too tall: between grades
      final dayBand = d.first;
      final grades = <List<TtLine>>[];
      for (final l in d.skip(1)) {
        if (l.kind == TtLineKind.grade || grades.isEmpty) grades.add([]);
        grades.last.add(l);
      }
      var cur = <PageLine>[PageLine(dayBand)];
      double curW = _weight([dayBand]);
      for (final g in grades) {
        final w = _weight(g);
        if (curW + w <= capacity) {
          cur.addAll(plain(g));
          curW += w;
          continue;
        }
        if (cur.length > 1) pages.add(cur);
        cur = [PageLine(dayBand, again: true)];
        curW = _weight([dayBand]);
        if (curW + w <= capacity) {
          cur.addAll(plain(g));
          curW += w;
          continue;
        }
        // one grade alone too tall: between its classes, its band again each time
        final gBand = g.first.kind == TtLineKind.grade ? g.first : null;
        final rows = g.where((x) => x.kind == TtLineKind.row).toList();
        var page = <PageLine>[PageLine(dayBand, again: true), if (gBand != null) PageLine(gBand)];
        var pw0 = _weight([dayBand, ?gBand]);
        for (final r in rows) {
          if (pw0 + 1 > capacity && page.any((x) => x.line.kind == TtLineKind.row)) {
            pages.add(page);
            page = [PageLine(dayBand, again: true), if (gBand != null) PageLine(gBand, again: true)];
            pw0 = _weight([dayBand, ?gBand]);
          }
          page.add(PageLine(r));
          pw0 += 1;
        }
        cur = page;
        curW = pw0;
      }
      if (cur.length > 1) pages.add(cur);
    }
  }
  return pages;
}

typedef _Fonts = ({pw.ThemeData? theme, pw.Font plain, pw.Font bold});

Future<_Fonts> _fonts(bool useFonts) async {
  _unicode = false;
  if (useFonts) {
    try {
      final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
      final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
      _unicode = true;
      return (theme: pw.ThemeData.withFont(base: base, bold: bold), plain: base, bold: bold);
    } catch (_) {
      _unicode = false;
    }
  }
  return (theme: null, plain: pw.Font.helvetica(), bold: pw.Font.helveticaBold());
}

/// How wide a text is at size 1 in the font that draws it (the letters drawn bold are a little wider for their stroke).
Measure _measurer(_Fonts f, pw.Document doc) {
  final cache = <String, double>{};
  final plain = f.plain.getFont(pw.Context(document: doc.document));
  final bold = f.bold.getFont(pw.Context(document: doc.document));
  return (s, b) => cache.putIfAbsent('${b ? 'b' : 'p'}$s', () => (b ? bold : plain).stringMetrics(_latin(s)).advanceWidth + (b && _unicode ? 0.05 : 0.0));
}

/// The pages the sheets among [sections] are planned as (tt_sheet.dart), with the fonts that draw them; what is drawn is exactly this.
Future<List<SheetPage>> planSections(
  TtBook book, {
  required String school,
  required List<TtSection> sections,
  required bool colour,
  PdfPageFormat format = PdfPageFormat.a4,
  bool landscape = true,
  bool useFonts = true,
  DateTime? printed,
}) async {
  final f = await _fonts(useFonts);
  final measure = _measurer(f, pw.Document());
  final page = landscape ? format.landscape : format.portrait;
  final made = DateFormat('d MMM yyyy').format(printed ?? DateTime.now());
  return [
    for (final sec in sections)
      if (sec.sheet != null && sec.layout.cols.isNotEmpty)
        ...planSheet(
          book,
          sec.sheet!,
          sec.layout,
          SheetOptions(width: page.width, height: page.height, colour: colour, measure: measure, school: _latin(school), made: made, day: sec.day),
          ref: sec.ref,
          title: _latin(sec.title),
          subjectColour: (id) => book.colours.subject[id],
        ),
  ];
}

/// The PDF of these sections. [useFonts] false keeps the built-in fonts (the tests read the words from them).
Future<Uint8List> timetablePdf(
  TtBook book, {
  required String school,
  required List<TtSection> sections,
  required bool colour,
  PdfPageFormat format = PdfPageFormat.a4,
  bool landscape = true,
  int daysPerPage = 0,
  TtArrange arrange = TtArrange.auto,
  bool useFonts = true,
  bool compress = true,
  DateTime? printed,
}) async {
  final f = await _fonts(useFonts);
  final theme = f.theme;
  final doc = pw.Document(theme: theme, title: _latin('$school - ${book.name}'), author: _latin(school), creator: 'Eduxal', compress: compress);
  final measure = _measurer(f, doc);
  final page = landscape ? format.landscape : format.portrait;
  final big = format.width > 1000 || format.height > 1000;
  final margin = big ? 30.0 : 24.0;
  final when = DateFormat('d MMM yyyy').format(printed ?? DateTime.now());
  final totalPages = <int>[];
  final plans = <(TtSection, List<List<PageLine>>)>[];
  final sheets = <(TtSection, List<SheetPage>)>[];
  final made = DateFormat('d MMM yyyy').format(printed ?? DateTime.now());
  final headH = big ? 44.0 : 36.0;
  final tableH = page.height - 2 * margin - headH;
  final tableW = page.width - 2 * margin;
  // the least a row may be: tall enough for the subject and the teacher, wide enough to read
  final minRow = big ? 28.0 : 20.0;
  for (final sec in sections) {
    if (sec.layout.cols.isEmpty) continue;
    if (sec.sheet != null) {
      final pages = planSheet(
        book,
        sec.sheet!,
        sec.layout,
        SheetOptions(width: page.width, height: page.height, colour: colour, measure: measure, school: _latin(school), made: made, day: sec.day),
        ref: sec.ref,
        title: _latin(sec.title),
        subjectColour: (id) => book.colours.subject[id],
      );
      if (pages.isNotEmpty) sheets.add((sec, pages));
      continue;
    }
    final capacity = (tableH - 36) / minRow;
    final pages = paginate(sec.layout.lines, capacity: capacity, perPage: daysPerPage, banded: sec.layout.banded);
    if (pages.isEmpty) continue;
    plans.add((sec, pages));
    totalPages.add(pages.length);
  }
  final count = totalPages.fold<int>(0, (a, b) => a + b);
  var n = 0;
  for (final (_, pages) in sheets) {
    for (final p in pages) {
      doc.addPage(pw.Page(pageFormat: page, margin: pw.EdgeInsets.zero, build: (c) => _sheetWidget(p, colour)));
    }
  }
  for (final (sec, pages) in plans) {
    for (var pi = 0; pi < pages.length; pi++) {
      n++;
      final label = count > 1 ? 'page $n of $count' : '';
      doc.addPage(
        pw.Page(
          pageFormat: page,
          margin: pw.EdgeInsets.all(margin),
          build: (c) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _head(school, book, sec.title, when, label, headH, big),
              _table(book, sec, pages[pi], colour, tableW, tableH, arrange, big),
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

/// A planned sheet (tt_sheet.dart) drawn: the boxes, then the thin and the thick lines, then the words.
pw.Widget _sheetWidget(SheetPage p, bool colour) {
  const black = PdfColors.black;
  final k = math.max(p.width, p.height) / 841.89;
  final thin = 0.5 * k;
  final out = <pw.Widget>[];
  for (final c in p.cells) {
    final fill = c.fill != null ? PdfColor.fromInt(c.fill!) : (c.kind == 'band' ? PdfColor.fromInt(0xFFE2E2E2) : null);
    out.add(
      pw.Positioned(
        left: c.rect.left,
        top: c.rect.top,
        child: pw.Container(width: c.rect.width, height: c.rect.height, decoration: pw.BoxDecoration(color: fill, border: pw.Border.all(color: black, width: thin))),
      ),
    );
  }
  for (final l in p.lines) {
    final horizontal = (l.y2 - l.y1).abs() < 0.001;
    out.add(
      pw.Positioned(
        left: horizontal ? l.x1 - l.width / 2 : l.x1 - l.width / 2,
        top: horizontal ? l.y1 - l.width / 2 : l.y1 - l.width / 2,
        child: pw.Container(width: horizontal ? (l.x2 - l.x1) + l.width : l.width, height: horizontal ? l.width : (l.y2 - l.y1) + l.width, color: black),
      ),
    );
  }
  for (final t in p.texts) {
    final lineH = t.size * 1.06;
    final slack = 3.0;
    for (var i = 0; i < t.lines.length; i++) {
      if (t.rotated) {
        out.add(
          pw.Positioned(
            left: t.rect.left,
            top: t.rect.top,
            child: pw.SizedBox(
              width: t.rect.width,
              height: t.rect.height,
              child: pw.Center(child: pw.Transform.rotateBox(unconstrained: true, angle: math.pi / 2, child: _text(t.lines[i], t.size, bold: t.bold, wrap: false))),
            ),
          ),
        );
        continue;
      }
      final (left, width, align) = switch (t.align) {
        SheetAlign.left => (t.rect.left, t.rect.width + slack, pw.Alignment.topLeft),
        SheetAlign.right => (t.rect.left - slack, t.rect.width + slack, pw.Alignment.topRight),
        SheetAlign.center => (t.rect.left - slack / 2, t.rect.width + slack, pw.Alignment.topCenter),
      };
      out.add(
        pw.Positioned(
          left: left,
          // the letters sit 0.12 of their size lower than the middle of their line in these fonts: lifted, capitals are centred in their box
          top: t.rect.top + i * lineH - 0.12 * t.size,
          child: pw.SizedBox(width: width, height: lineH, child: pw.Align(alignment: align, child: _text(t.lines[i], t.size, bold: t.bold, wrap: false))),
        ),
      );
    }
  }
  return pw.SizedBox(width: p.width, height: p.height, child: pw.Stack(overflow: pw.Overflow.clip, children: out));
}

final _muted = PdfColor.fromInt(0xFF4A4F63);
final _rule = PdfColor.fromInt(0xFF6B7088);

pw.Widget _head(String school, TtBook book, String title, String when, String page, double h, bool big) {
  final f = big ? 1.25 : 1.0;
  return pw.SizedBox(
    height: h,
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _text(title, 15 * f, bold: true),
              pw.SizedBox(height: 2),
              _text([school, ?book.termName, book.name].where((x) => x.isNotEmpty).toSet().join('  ·  '), 8.5 * f, color: _muted, maxLines: 1),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _text(when, 8.5 * f, color: _muted),
            if (page.isNotEmpty) pw.SizedBox(height: 2),
            if (page.isNotEmpty) _text(page, 8.5 * f, color: _muted),
          ],
        ),
      ],
    ),
  );
}

/// The table of one page, drawn to fill [w] by [h] exactly.
pw.Widget _table(TtBook b, TtSection sec, List<PageLine> lines, bool colour, double w, double h, TtArrange arrange, bool big) {
  final lay = sec.layout;
  final cols = lay.cols;
  // --- widths: the names, then the times; breaks are narrow. A person's own sizes keep their proportions. ---
  const ref = 1200.0;
  final auto = TtMetrics.compute(layout: lay, width: ref, textScale: 1, phone: false);
  final mine = arrange.isAuto ? auto : TtMetrics.compute(layout: lay, width: ref, textScale: 1, phone: false, arrange: arrange);
  final weights = [for (var i = 0; i < cols.length; i++) cols[i].lesson ? 1.0 * (mine.colW[i] / auto.colW[i]).clamp(0.3, 4.0) : 0.34 * (mine.colW[i] / auto.colW[i]).clamp(0.3, 4.0)];
  final nameRatio = (mine.nameW / auto.nameW).clamp(0.5, 2.5);
  final longest = [for (final r in lay.rows) ...r.labels].fold<int>(3, (a, s) => math.max(a, s.length));
  var nameW = ((longest * 5.9 + 14) * (big ? 1.25 : 1.0) * nameRatio).clamp(38.0, w * 0.16);
  final lessons = cols.where((c) => c.lesson).length, breaks = cols.length - lessons;
  var unitW = (w - nameW) / math.max(1.0, weights.fold<double>(0, (a, b) => a + b));
  // a break is at least a thin column, at most about a third of a lesson
  var colW = [for (final x in weights) x * unitW];
  final minBreak = big ? 14.0 : 11.0;
  if (breaks > 0) {
    final fixed = <int>{};
    for (var i = 0; i < cols.length; i++) {
      if (!cols[i].lesson && colW[i] < minBreak) {
        colW[i] = minBreak;
        fixed.add(i);
      }
    }
    final rest = w - nameW - fixed.length * minBreak;
    final sum = [for (var i = 0; i < cols.length; i++) if (!fixed.contains(i)) weights[i]].fold<double>(0, (a, b) => a + b);
    unitW = rest / math.max(sum, 0.001);
    colW = [for (var i = 0; i < cols.length; i++) fixed.contains(i) ? minBreak : weights[i] * unitW];
  }
  final colX = <double>[];
  var x = nameW;
  for (final cw in colW) {
    colX.add(x);
    x += cw;
  }
  final lessonW = lessons == 0 ? unitW : colW[cols.indexWhere((c) => c.lesson)];
  // --- heights: bands are slim, the rest of the height is shared by the class rows ---
  final nRows = lines.where((l) => l.line.kind == TtLineKind.row).length;
  final nDay = lines.where((l) => l.line.kind == TtLineKind.day).length;
  final nGrade = lines.where((l) => l.line.kind == TtLineKind.grade).length;
  final base = math.min(lessonW / 8.6, 15.0);
  final headH = (base * 3.9).clamp(24.0, 56.0);
  var dayH = (base * 1.9).clamp(14.0, 30.0), gradeH = (base * 1.5).clamp(11.0, 22.0);
  var rowH = (h - headH - nDay * dayH - nGrade * gradeH) / math.max(1, nRows);
  if (rowH < 10) {
    dayH = 12;
    gradeH = 10;
    rowH = (h - headH - nDay * dayH - nGrade * gradeH) / math.max(1, nRows);
  }
  // type grows with the box, but never more than the box can hold: two lines of the subject, one of the teacher
  final font = math.min(lessonW / 8.6, math.max(5.0, rowH / 3.6)).clamp(5.0, 17.0);
  final children = <pw.Widget>[];
  // the outside of the table
  children.add(pw.Positioned(left: 0, top: 0, child: pw.Container(width: w, height: h, decoration: pw.BoxDecoration(border: pw.Border.all(color: _rule, width: 0.8)))));
  // ---- the head row ----
  children.add(pw.Positioned(left: 0, top: 0, child: pw.Container(width: w, height: headH, color: PdfColor.fromInt(0xFFF1F2F6))));
  for (var i = 0; i < cols.length; i++) {
    final c = cols[i];
    if (!c.lesson) {
      children.add(
        pw.Positioned(
          left: colX[i],
          top: 0,
          child: pw.Container(
            width: colW[i],
            height: headH,
            color: PdfColor.fromInt(0xFFE6E8EE),
            alignment: pw.Alignment.center,
            child: pw.Transform.rotateBox(unconstrained: true, angle: math.pi / 2, child: _text(c.name ?? 'Break', math.min(math.min(base * 0.85, colW[i] * 0.75), (headH - 4) / (math.max(4, (c.name ?? 'Break').length) * 0.6)), color: _muted, maxLines: 1)),
          ),
        ),
      );
      continue;
    }
    final one = colW[i] >= base * 9.5;
    children.add(
      pw.Positioned(
        left: colX[i],
        top: 0,
        child: pw.Container(
          width: colW[i],
          height: headH,
          alignment: pw.Alignment.center,
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              if (c.number.isNotEmpty) _text(c.number, base * 1.35, bold: true),
              if (one) _text('${hm(c.starts)} - ${hm(c.ends)}', base * 0.82, bold: true) else ...[_text(hm(c.starts), base * 0.82, bold: true), _text(hm(c.ends), base * 0.78, color: _muted)],
            ],
          ),
        ),
      ),
    );
  }
  children.add(pw.Positioned(left: 0, top: headH - 0.4, child: pw.Container(width: w, height: 0.8, color: _rule)));
  // ---- the lines ----
  var y = headH;
  final bodyTop = headH;
  final rowSpots = <(double, TtRow)>[];
  for (final l in lines) {
    final k = l.line;
    switch (k.kind) {
      case TtLineKind.day:
        children.add(
          pw.Positioned(
            left: 0,
            top: y,
            child: pw.Container(
              width: w,
              height: dayH,
              padding: const pw.EdgeInsets.symmetric(horizontal: 5),
              alignment: pw.Alignment.centerLeft,
              color: PdfColor.fromInt(0xFFE4E7F0),
              child: _text(l.again ? '${k.text} (continued)' : k.text, math.min(dayH * 0.62, base * 1.3), bold: true),
            ),
          ),
        );
        y += dayH;
      case TtLineKind.grade:
        children.add(
          pw.Positioned(
            left: 0,
            top: y,
            child: pw.Container(
              width: w,
              height: gradeH,
              padding: const pw.EdgeInsets.symmetric(horizontal: 5),
              alignment: pw.Alignment.centerLeft,
              color: PdfColor.fromInt(0xFFF3F4F8),
              child: _text(l.again ? '${k.text} (continued)' : k.text, math.min(gradeH * 0.66, base * 1.1), bold: true, color: _muted),
            ),
          ),
        );
        y += gradeH;
      case TtLineKind.row:
        rowSpots.add((y, k.row!));
        y += rowH;
    }
  }
  // the line between the names and the lessons, under the bands
  final bodyEnd = y;
  children.insert(2, pw.Positioned(left: nameW - 0.5, top: bodyTop, child: pw.Container(width: 1.1, height: h - bodyTop, color: _rule)));
  for (final (top, r) in rowSpots) {
    children.addAll(_row(b, r, lay, sec.kind, colour, top, nameW, colW, colX, rowH, w, font, base));
  }
  children.add(pw.Positioned(left: 0, top: math.min(bodyEnd, h - 0.4), child: pw.Container(width: w, height: 0.8, color: _rule)));
  return pw.SizedBox(width: w, height: h, child: pw.Stack(overflow: pw.Overflow.clip, children: children));
}

List<pw.Widget> _row(TtBook b, TtRow r, TtLayout lay, TtViewKind kind, bool colour, double top, double nameW, List<double> colW, List<double> colX, double rowH, double w, double font, double base) {
  final cols = lay.cols;
  final out = <pw.Widget>[];
  // the name, and the quiet places (breaks, other bell times)
  final name = r.labels.isEmpty ? '' : r.labels.last;
  out.add(
    pw.Positioned(
      left: 0,
      top: top,
      child: pw.Container(
        width: nameW,
        height: rowH,
        padding: const pw.EdgeInsets.symmetric(horizontal: 4),
        alignment: pw.Alignment.centerLeft,
        child: name.contains(' ')
            ? _text(name, math.min(font * 1.15, rowH * 0.5), bold: true, maxLines: 2)
            : pw.FittedBox(fit: pw.BoxFit.scaleDown, alignment: pw.Alignment.centerLeft, child: _text(name, math.min(font * 1.15, rowH * 0.5), bold: true, maxLines: 1)),
      ),
    ),
  );
  for (var i = 0; i < cols.length; i++) {
    final c = cols[i];
    final away = c.lesson && r.has != null && !r.has!.contains((c.starts, c.ends));
    if (!c.lesson || away) {
      out.add(pw.Positioned(left: colX[i], top: top, child: pw.Container(width: colW[i], height: rowH, color: PdfColor.fromInt(c.lesson ? 0xFFEBECF0 : 0xFFF2F3F6))));
    }
  }
  out.add(pw.Positioned(left: 0, top: top + rowH - 0.2, child: pw.Container(width: w, height: 0.4, color: PdfColor.fromInt(0xFFD8DBE4))));
  // lessons side by side when two weeks share a time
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
  final gap = 1.1;
  for (var i = 0; i < sorted.length; i++) {
    final l = sorted[i];
    final span = columnsOf(cols, l);
    if (span == null) continue;
    final first = span.$1, last = span.$2;
    final lines = cellLines(b, l, kind);
    final h = rowH / n;
    final bw = colX[last] + colW[last] - colX[first] - 2 * gap;
    final bh = h - 2 * gap;
    final stripe = math.max(1.6, math.min(3.2, bw * 0.05)) * (l.isJoint ? 1.5 : 1.0);
    final edge = colour ? _pdf(lessonEdge(b, l)) : PdfColors.black;
    final tFont = math.min(font, math.max(4.6, bh / 2.5));
    out.add(
      pw.Positioned(
        left: colX[first] + gap,
        top: top + lanes[i] * h + gap,
        child: pw.Container(
          width: bw,
          height: bh,
          decoration: pw.BoxDecoration(
            color: colour ? null : PdfColors.white,
            gradient: colour ? _gradient(b, l, kind) : null,
            borderRadius: pw.BorderRadius.circular(1.8),
            border: colour ? null : pw.Border.all(color: PdfColors.black, width: l.isJoint ? 0.9 : 0.5),
          ),
          child: pw.ClipRRect(
            horizontalRadius: 1.8,
            verticalRadius: 1.8,
            child: pw.Stack(
              children: [
                pw.Positioned(left: 0, top: 0, child: pw.Container(width: stripe, height: bh, color: edge)),
                pw.Positioned(
                  left: stripe + 2.2,
                  top: 0,
                  child: pw.Container(
                    width: math.max(1, bw - stripe - 3.5),
                    height: bh,
                    alignment: pw.Alignment.centerLeft,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        _text(lines[0], tFont, bold: true, maxLines: bh > tFont * 3.4 ? 2 : 1),
                        if (lines.length > 1 && lines[1].isNotEmpty) _text(lines[1], tFont * 0.88, maxLines: 1, color: PdfColor.fromInt(0xFF30344C)),
                        if (lines.length > 2 && lines[2].isNotEmpty && n == 1 && bh > tFont * 4.4) _text(lines[2], tFont * 0.8, maxLines: 1, color: _muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  return out;
}

pw.LinearGradient _gradient(TtBook b, TtLesson l, TtViewKind kind) =>
    pw.LinearGradient(begin: pw.Alignment.topLeft, end: pw.Alignment.bottomRight, colors: [for (final c in lessonTints(b, l, kind: kind)) _pdf(c)]);

// ---------------------------------------------------------------------------------------------------------------------------------
// What to print

/// The sections to print for what the person chose. [all] puts every grade, class, teacher or subject on a page of its own. A [filter] narrows
/// what one section holds (a grade, class or day) and its heading says so; sets made with [all] are never narrowed.
List<TtSection> sectionsToPrint(TtBook b, {required TtViewKind kind, String? grade, String? stream, String? teacher, String? subject, bool all = false, bool poster = false, int day = 0, TtFilter filter = TtFilter.none}) {
  final f = all ? TtFilter.none : filter;
  final onlyDay = TtFilter(day: f.day);
  switch (kind) {
    case TtViewKind.full:
      final title = filteredTitle(b, 'Full timetable', onlyDay);
      if (poster) return [TtSection(title, fullLayout(b, onlyDay: f.day), kind, sheet: SheetKind.poster, day: f.day ?? day)];
      return [TtSection(title, fullLayout(b, onlyDay: f.day), kind)];
    case TtViewKind.grades:
      final gs = all
          ? b.grades
          : [
              for (final g in b.grades)
                if (g.id == grade) g,
            ];
      return [for (final g in gs) TtSection(filteredTitle(b, g.name, onlyDay), gradeLayout(b, g.id, onlyDay: f.day), kind, sheet: poster ? SheetKind.poster : null, day: f.day ?? day)];
    case TtViewKind.classes:
      final cs = all
          ? b.classes(grade: grade)
          : [
              for (final c in b.classes())
                if (c.id == stream) c,
            ];
      return [for (final c in cs) TtSection(filteredTitle(b, c.label, onlyDay), classLayout(b, c.id, day: f.day), kind, sheet: SheetKind.classSheet, ref: c.id)];
    case TtViewKind.teacher:
      final ts = all ? b.teachersWithLessons : [?teacher];
      return [for (final t in ts) TtSection(filteredTitle(b, b.teacherName(t), f), teacherLayout(b, t, filter: f), kind, sheet: SheetKind.teacherSheet, ref: t)];
    case TtViewKind.subject:
      final ss = all ? b.subjectsWithLessons : [?subject];
      return [for (final s in ss) TtSection(filteredTitle(b, b.subjectName(s), f), subjectLayout(b, s, filter: f), kind, sheet: SheetKind.subjectSheet, ref: s)];
  }
}

/// What the person chose in the preview.
class TtPrintChoices {
  TtPrintChoices({required this.kind, this.which, this.colour = false, this.a3 = false, this.sideways = true, this.days = 0, this.mine = false, this.poster = false, this.posterDay = 0, this.shown = true});
  TtViewKind kind;

  /// Print what the screen shows, with its filters; false the whole set ([kind], [which]).
  bool shown;

  /// The full or grade view printed as a wall poster, a page for each day ([posterDay] 0 every day, else the weekday) instead of the whole week.
  bool poster;
  int posterDay;

  /// The grade, teacher or subject; null for all of them. For Grades a class sheet for each class is 'c:' and a grade's id, or 'c:*' for every class.
  String? which;
  bool colour, a3, sideways, mine;

  /// Days on a page: 0 all of them, else 1, 2 or 3.
  int days;
}

String _fileName(String name, String view) => '$name-$view'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

/// The sections for the set chosen in the preview, apart from what is shown: every grade, every class of a grade, every teacher or subject.
List<TtSection> sectionsOfSet(TtBook book, TtPrintChoices c) {
  final w = c.which;
  if (c.kind == TtViewKind.grades && w != null && w.startsWith('c:')) {
    final g = w.substring(2);
    return sectionsToPrint(book, kind: TtViewKind.classes, all: true, grade: g == '*' ? null : g);
  }
  return sectionsToPrint(
    book,
    kind: c.kind,
    grade: w,
    stream: w,
    teacher: w,
    subject: w,
    all: w == null && c.kind != TtViewKind.full,
    poster: c.poster && (c.kind == TtViewKind.full || c.kind == TtViewKind.grades),
    day: c.posterDay,
  );
}

/// The sections of what the screen shows: the view with its grade, class, teacher, subject and day, as filtered.
List<TtSection> sectionsShown(TtBook book, TtPrintChoices c, {String? grade, String? stream, String? teacher, String? subject, TtFilter filter = TtFilter.none}) {
  final asClass = c.kind == TtViewKind.grades && stream != null;
  return sectionsToPrint(
    book,
    kind: asClass ? TtViewKind.classes : c.kind,
    grade: grade,
    stream: stream,
    teacher: teacher,
    subject: subject,
    poster: c.poster && !asClass && (c.kind == TtViewKind.full || c.kind == TtViewKind.grades),
    day: c.posterDay,
    filter: filter,
  );
}

/// Opens the preview of what to print, with its choices (the paper, sideways or upright, colour or plain, what is shown or the whole set, how many
/// days on a page); the pages change as the choices change. Print and Save are in the preview. [filter] is the day (and, for a teacher or a
/// subject, the grade and class) the screen is narrowed to: the paper is exactly that, and its heading says it.
Future<void> printTimetable(
  BuildContext context,
  TtBook book, {
  required TtViewKind kind,
  String? grade,
  String? stream,
  String? teacher,
  String? subject,
  TtFilter filter = TtFilter.none,
  required String school,
  required bool whole,
  TtArrange arrange = TtArrange.auto,

  /// What to print instead of the views (a student's week).
  List<TtSection>? sections,

  /// Plain black on white unless chosen otherwise.
  bool colour = false,
}) {
  final c = TtPrintChoices(kind: kind == TtViewKind.classes ? TtViewKind.grades : kind, colour: colour);
  final isClass = kind == TtViewKind.grades && stream != null;
  List<TtSection> pick() {
    if (sections != null) return sections;
    if (c.shown || !whole) return sectionsShown(book, c, grade: grade, stream: stream, teacher: teacher, subject: subject, filter: filter);
    return sectionsOfSet(book, c);
  }

  return openPdfPreview(
    context,
    title: 'Print the timetable',
    file: '${_fileName(book.name, sections != null ? 'week' : c.kind.name)}.pdf',
    make: () => timetablePdf(
      book,
      school: school,
      sections: pick(),
      colour: c.colour,
      format: c.a3 ? PdfPageFormat.a3 : PdfPageFormat.a4,
      landscape: c.sideways,
      daysPerPage: c.days,
      arrange: c.mine ? arrange : TtArrange.auto,
    ),
    options: (ctx) => _Choices(book: book, c: c, whole: whole && sections == null, hasMine: !arrange.isAuto, shownWords: sections == null ? [for (final s in pick()) s.title].take(1).join() : '', isClass: isClass, filtered: filter.day != null),
  );
}

class _Choices extends StatefulWidget {
  const _Choices({required this.book, required this.c, required this.whole, required this.hasMine, required this.shownWords, required this.isClass, required this.filtered});
  final TtBook book;
  final TtPrintChoices c;
  final bool whole, hasMine, isClass, filtered;

  /// The heading of what is shown, said under "As shown".
  final String shownWords;
  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  TtPrintChoices get c => widget.c;

  void _set(VoidCallback f) {
    setState(f);
    PdfPreviewScope.maybeOf(context)?.refresh();
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(t, style: Ex.text(size: 13, weight: FontWeight.w700, color: kMuted)),
  );

  List<ExChoice<String>> _choices() {
    final b = widget.book;
    switch (c.kind) {
      case TtViewKind.full:
        return const [];
      case TtViewKind.grades:
        return [
          for (final g in b.grades) ExChoice(g.id, '${g.name}, all classes together'),
          ExChoice('c:*', 'Every class of the school, a page each'),
          for (final g in b.grades) ExChoice('c:${g.id}', 'Every class of ${g.name}, a page each'),
        ];
      case TtViewKind.classes:
        return [for (final s in b.classes()) ExChoice(s.id, s.label)];
      case TtViewKind.teacher:
        return [for (final t in b.teachersWithLessons) ExChoice(t, b.teacherName(t))];
      case TtViewKind.subject:
        return [for (final s in b.subjectsWithLessons) ExChoice(s, b.subjectName(s))];
    }
  }

  String get _all => switch (c.kind) {
    TtViewKind.grades => 'Every grade, a page each',
    TtViewKind.classes => 'Every class, a page each',
    TtViewKind.teacher => 'Every teacher, a page each',
    TtViewKind.subject => 'Every subject, a page each',
    TtViewKind.full => '',
  };

  /// Does the paper hold the table of days and classes (whole week, or a poster for each day) and not a sheet of one class, teacher or subject?
  bool get _table {
    if (c.shown || !widget.whole) return !widget.isClass && (c.kind == TtViewKind.full || c.kind == TtViewKind.grades);
    return (c.kind == TtViewKind.full || c.kind == TtViewKind.grades) && !(c.which ?? '').startsWith('c:');
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices();
    final first = choices.isEmpty ? null : choices.first.value;
    final h = isWide(context) ? 36.0 : 44.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.whole) ...[
          _label('Print'),
          Segments<bool>(key: const ValueKey('print-mode'), items: const [(true, 'As shown'), (false, 'The whole set')], value: c.shown, height: h, onChanged: (v) => _set(() => c.shown = v)),
          if (c.shown && widget.shownWords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(widget.shownWords, key: const ValueKey('print-words'), style: Ex.text(size: 13.5, color: kMuted)),
          ],
          if (!c.shown) ...[
            _label('What'),
            ExSelect<TtViewKind>(
              label: 'What',
              showLabel: false,
              choices: const [
                ExChoice(TtViewKind.full, 'Full timetable'),
                ExChoice(TtViewKind.grades, 'Grades and classes'),
                ExChoice(TtViewKind.teacher, 'Teachers'),
                ExChoice(TtViewKind.subject, 'Subjects'),
              ],
              value: c.kind,
              onChanged: (k) => _set(() {
                c.kind = k ?? c.kind;
                c.which = null;
              }),
            ),
            if (c.kind != TtViewKind.full) ...[
              _label('Which'),
              ExSelect<String>(
                label: 'Which',
                showLabel: false,
                choices: [ExChoice<String>('*', _all), ...choices],
                value: c.which ?? '*',
                onChanged: (v) => _set(() => c.which = v == null || v == '*' ? null : v),
              ),
            ],
          ],
        ] else if (widget.shownWords.isNotEmpty) ...[
          _label('Print'),
          Text(widget.shownWords, key: const ValueKey('print-words'), style: Ex.text(size: 13.5, color: kMuted)),
        ],
        _label('Paper'),
        Segments<bool>(items: const [(false, 'A4'), (true, 'A3')], value: c.a3, height: h, onChanged: (v) => _set(() => c.a3 = v)),
        _label('Turn'),
        Segments<bool>(items: const [(true, 'Sideways'), (false, 'Upright')], value: c.sideways, height: h, onChanged: (v) => _set(() => c.sideways = v)),
        _label('Ink'),
        Segments<bool>(items: const [(true, 'Colour'), (false, 'Plain')], value: c.colour, height: h, onChanged: (v) => _set(() => c.colour = v)),
        if (_table) ...[
          _label('Print as'),
          Segments<bool>(items: const [(false, 'Whole week'), (true, 'Poster by day')], value: c.poster, height: h, onChanged: (v) => _set(() => c.poster = v)),
        ],
        if (_table && c.poster && !(c.shown && widget.filtered)) ...[
          _label('Day'),
          Segments<int>(
            items: [(0, 'All days'), for (final d in widget.book.days) (d, dayNames[d - 1].substring(0, 3))],
            value: c.posterDay,
            height: h,
            onChanged: (v) => _set(() => c.posterDay = v),
          ),
        ] else if (_table && !c.poster) ...[
          _label('Days on a page'),
          Segments<int>(items: const [(0, 'All'), (1, '1'), (2, '2'), (3, '3')], value: c.days, height: h, onChanged: (v) => _set(() => c.days = v)),
        ],
        if (widget.hasMine) ...[
          _label('Sizes'),
          Segments<bool>(items: const [(false, 'Made to fit'), (true, 'My sizes')], value: c.mine, height: h, onChanged: (v) => _set(() => c.mine = v)),
        ],
        if (first == null && c.kind != TtViewKind.full) const SizedBox.shrink(),
      ],
    );
  }
}

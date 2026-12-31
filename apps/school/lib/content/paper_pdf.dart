// Assessment and homework papers, built by the app (not the backend), one personal paper per
// student in a single PDF. A4, 15 mm margins. Answer spaces print at their exact sizes from
// space_geom.dart (lines 8 mm apart, grid squares 5 mm, graphs in cm). QR codes (layout agreed with
// the school engine, school/docs/protocol.md "Lessons, questions and papers"; binary):
//   page:     layout (3 with answer spaces, 4 compact) · student (12) · assessment or homework id (12) · page (1) · pages (1) · questions (1) · marks (2) = 30 bytes
//             at the TOP right of every page, 18 mm, level Q (papers printed before had layout 2: 15 mm at the bottom, level M)
//   question: 1 (layout) · question id (12) · version id (12)                              = 25 bytes, level M, 11 mm at the right of the question's first line
//             (on a compact paper, which is not scanned, 10 mm in front of the question's number)
// The first page names the student and their admission number. A compact paper has no answer spaces: only the questions, close together,
// for an exercise book.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/ids.dart';
import 'package:eduxal_core/content.dart';
import 'store.dart';

/// Page code layouts: 2 and 1 are older papers (the code at the bottom); 3 has answer spaces; 4 is compact (nothing to scan).
const layoutSpaces = 3;
const layoutCompact = 4;

/// The code at the top of a page: whose paper it is and which page, and how many pages, questions
/// and marks this student's paper has, so a missing page or question is noticed when it is scanned.
Uint8List pageCode(String student, String item, int page, {required int pages, required int questions, required int marks, int layout = layoutSpaces}) =>
    Uint8List.fromList([layout, ...bytesOf(student), ...bytesOf(item), page.clamp(1, 255), pages.clamp(1, 255), questions.clamp(0, 255), (marks >> 8) & 255, marks & 255]);

Uint8List questionCode(String question, String version) => Uint8List.fromList([1, ...bytesOf(question), ...bytesOf(version)]);

/// One question on a paper: the published version pinned for marking.
class PaperQuestion {
  PaperQuestion(this.id, this.version, this.lesson, this.q, {this.unreviewed = false});
  final bool unreviewed;
  final String id;
  final String version;
  final String? lesson;
  final Question q;
}

class StudentPaper {
  StudentPaper({required this.student, required this.name, required this.number, required this.klass, required this.questions});
  final String student;
  final String name;
  final String number; // admission number
  final String klass;
  final List<PaperQuestion> questions;
  int get marks => questions.fold(0, (a, q) => a + q.q.marks);
}

/// 45 -> 45 minutes, 60 -> 1 hour, 150 -> 2 hours 30 minutes.
String paperTime(int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  return [if (h > 0) h == 1 ? '1 hour' : '$h hours', if (m > 0) m == 1 ? '1 minute' : '$m minutes'].join(' ');
}

/// The time suggested for a paper: about a minute and a half a mark, to the nearest five minutes.
int suggestedMinutes(int marks) => ((marks * 1.5) / 5).round() * 5;

class PaperInfo {
  PaperInfo({required this.school, required this.title, required this.subject, required this.item, this.due, this.minutes, this.logo});
  /// The school's logo (a picture file), drawn small at the top of a paper's first page; none when the school has no logo.
  final Uint8List? logo;
  final String school;
  final String title;
  final String subject;
  final String item; // assessment or homework id
  final String? due;
  final int? minutes;
}

/// What each student wrote by hand, for a generated paper: [words] is `student/question` -> one text per part. Drawn in
/// [font] (Caveat) a little differently for every answer: slant, size and position vary, and the writing is cut off at the edge
/// of its answer space so it never reaches the printed text or the QR codes.
class Hand {
  Hand(this.font, this.words, {this.seed = 1});
  final pw.Font font;
  final Map<String, List<String>> words;
  final int seed;
  String? text(String student, String question, int part) {
    final w = words['$student/$question'];
    return w != null && part < w.length && w[part].trim().isNotEmpty ? w[part].trim() : null;
  }
}

/// The font file the hand-writing uses (Caveat, SIL Open Font License: assets/fonts/caveat/OFL.txt).
Future<pw.Font> handFont() async => pw.Font.ttf(await rootBundle.load('assets/fonts/caveat/Caveat.ttf'));

/// The size and the words that fit a box of [w] by [h] points, starting at [start] points: smaller when the text is long, and cut
/// with … when even the smallest size does not hold it. Caveat letters are about 0.4 em wide and lines 1.2 em apart (with room to spare).
({double size, String shown}) handFit(String text, double w, double h, double start) {
  var size = start;
  int lines(double s) => math.max(1, (text.length * s * 0.4 / w).ceil());
  while (size > 6 && lines(size) * size * 1.2 > h) {
    size -= 0.5;
  }
  final int room = math.max<int>(1, (h / (size * 1.2)).floor()) * math.max<int>(1, (w / (size * 0.4)).floor());
  return (size: size, shown: text.length > room ? '${text.substring(0, math.max(0, room - 2))}…' : text);
}

/// The writing, laid inside a box of [wMm] by [hMm]: smaller when it is long, and cut with … when it still does not fit.
pw.Widget handWritten(Hand hand, String text, double wMm, double hMm, String key) {
  final rnd = math.Random(key.codeUnits.fold<int>(hand.seed, (h, c) => (h * 31 + c) & 0x7fffffff));
  final w = wMm * _mm - 4 * _mm, h = hMm * _mm - 1 * _mm;
  final fit = handFit(text, w, h, 12.5 + rnd.nextDouble() * 2.5);
  final size = fit.size, shown = fit.shown;
  final angle = (rnd.nextDouble() - 0.5) * 0.07; // up to about 2 degrees either way
  final dx = (1 + rnd.nextDouble() * 4) * _mm, dy = rnd.nextDouble() * 1.5 * _mm;
  return pw.Positioned.fill(
    child: pw.ClipRect(
      child: pw.Stack(overflow: pw.Overflow.clip, children: [
        pw.Positioned(
          left: dx,
          top: dy,
          child: pw.Transform.rotate(
            angle: angle,
            child: pw.SizedBox(width: w - dx, child: pw.Text(shown, style: pw.TextStyle(font: hand.font, fontSize: size, color: const PdfColor(0.10, 0.12, 0.42), lineSpacing: 1))),
          ),
        ),
      ]),
    ),
  );
}

const _mm = PdfPageFormat.mm;
const _ink = PdfColor.fromInt(0xFF141A4A);
const _muted = PdfColor.fromInt(0xFF5B6272);
const _fs = 11.0; // body size, pt

PdfColor _tone(double t) => PdfColor(0.08 + 0.92 * t, 0.10 + 0.90 * t, 0.29 + 0.71 * t);

/// Builds every student's paper into one PDF. [space] false makes the compact kind: only the questions, close together, to be answered in an
/// exercise book. The page code is in the header, which needs the number of pages: the papers are laid out once to count them, then again.
/// [pagesOut] gets how many pages each student's paper came to (by student), so the school can know a missing page before the first scan.
Future<Uint8List> buildPapers(PaperInfo info, List<StudentPaper> papers, ContentStore store, {Hand? hand, bool space = true, Map<String, int>? pagesOut, void Function(int done, int of)? progress, bool Function()? cancelled}) async {
  final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
  final r = _Renderer(store, hand, !space);
  await r.prepare(papers);
  final counts = <String, int>{};
  // A page is laid out as it is added, so after each student the screen gets its turn: a class of sixty does not freeze it.
  var step = 0;
  Future<Uint8List> pass(Map<String, int> known, {required bool last}) async {
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: base, bold: bold, italic: base, boldItalic: bold),
      title: info.title,
      author: info.school,
    );
    for (final p in papers) {
      if (cancelled?.call() == true) throw const PapersCancelled();
      progress?.call(step++, papers.length * 2);
      await Future<void>.delayed(Duration.zero);
      int? first;
      var pages = known[p.student] ?? 1;
      pw.Widget code(int page) => pw.BarcodeWidget.fromBytes(
        barcode: Barcode.qrCode(errorCorrectLevel: BarcodeQRCorrectionLevel.quartile),
        data: pageCode(p.student, info.item, page, pages: pages, questions: p.questions.length, marks: p.marks, layout: space ? layoutSpaces : layoutCompact),
        width: pageQr,
        height: pageQr,
        drawText: false,
      );
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.copyWith(marginLeft: 15 * _mm, marginRight: 15 * _mm, marginTop: pageTop, marginBottom: 12 * _mm),
          header: (c) {
            first ??= c.pageNumber;
            final page = c.pageNumber - first! + 1;
            counts[p.student] = math.max(counts[p.student] ?? 1, page);
            return space ? (page == 1 ? _firstHead(info, p, code(page)) : _runningHead(info, p, code(page))) : _compactHead(info, p, page == 1, code(page));
          },
          footer: (c) {
            final page = c.pageNumber - (first ?? c.pageNumber) + 1;
            return pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('${p.name} · ${p.number} · page $page of ${known[p.student] ?? counts[p.student] ?? 1}', style: pw.TextStyle(fontSize: 8, color: _muted)),
                ),
              ],
            );
          },
          build: (c) => [
            for (final (i, q) in p.questions.indexed) r.question(i + 1, q, student: p.student),
            pw.SizedBox(height: space ? 6 * _mm : 2 * _mm),
            pw.Center(
              child: pw.Text('End of paper', style: pw.TextStyle(fontSize: 9, color: _muted)),
            ),
          ],
        ),
      );
    }
    return doc.save(enableEventLoopBalancing: true);
  }

  await pass(const {}, last: false);
  final out = await pass(Map.of(counts), last: true);
  pagesOut?.addAll(counts);
  return out;
}

/// Making the papers was stopped (the person left the preview).
class PapersCancelled implements Exception {
  const PapersCancelled();
}

/// The teacher's marking scheme: every question used on any paper once, with its answer and
/// rubric points (the same version the papers pinned).
Future<Uint8List> buildScheme(PaperInfo info, List<StudentPaper> papers, ContentStore store) async {
  final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: base, bold: bold, italic: base, boldItalic: bold),
    title: '${info.title} marking scheme',
  );
  final r = _Renderer(store);
  final seen = <String>{};
  final qs = [
    for (final p in papers)
      for (final q in p.questions)
        if (seen.add('${q.id}/${q.version}')) q,
  ];
  // answers and rubric points carry maths too
  await r.prepare([
    StudentPaper(
      student: '',
      name: '',
      number: '',
      klass: '',
      questions: [
        for (final q in qs)
          PaperQuestion(
            'answers-${q.id}',
            q.version,
            q.lesson,
            Question(
              stem: [
                for (final p in q.q.parts) ...['${p.answer ?? ''}', for (final x in p.rubric) x.point],
              ].join('\n\n'),
              media: q.q.media,
            ),
          ),
        ...qs,
      ],
    ),
  ]);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.copyWith(marginLeft: 15 * _mm, marginRight: 15 * _mm, marginTop: 14 * _mm, marginBottom: 12 * _mm),
      header: (c) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5 * _mm),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('${info.school} · marking scheme, for the teacher', style: pw.TextStyle(fontSize: 9, color: _muted)),
            pw.Text(
              info.title,
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _ink),
            ),
            pw.Text('${qs.length} ${qs.length == 1 ? 'question' : 'questions'} across ${papers.length} ${papers.length == 1 ? 'paper' : 'papers'} · page ${c.pageNumber}', style: pw.TextStyle(fontSize: 9, color: _muted)),
          ],
        ),
      ),
      build: (c) => [for (final (i, q) in qs.indexed) r.scheme(i + 1, q)],
    ),
  );
  return doc.save();
}

/// Where the page code sits: 18 mm, its top edge 14 mm from the top of the paper, its right edge at the right margin (layout 3 in school/src/marking/layout.ts).
const pageQr = 18 * _mm;
const pageTop = 14 * _mm;

pw.Widget _compactHead(PaperInfo info, StudentPaper p, bool first, pw.Widget code) => pw.Container(
  height: pageQr,
  margin: const pw.EdgeInsets.only(bottom: 4 * _mm),
  child: pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(info.school, style: pw.TextStyle(fontSize: 8.5, color: _muted)),
            pw.Text(info.title, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _ink)),
            pw.Text('${p.name} · ${p.number} · ${p.klass}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink)),
            pw.Text(
              first ? '${[info.subject, '${p.marks} marks', if (info.minutes != null) 'time: ${paperTime(info.minutes!)}', if (info.due != null) 'due ${info.due}'].join(' · ')} · answer in your exercise book, numbering each answer' : 'Answer in your exercise book',
              style: pw.TextStyle(fontSize: 8, color: _muted),
            ),
          ],
        ),
      ),
      code,
    ],
  ),
);

/// The school's logo as the pdf makes it, or null when there is none or it cannot be read (a paper is never held up by a logo).
pw.ImageProvider? _logoOf(PaperInfo info) {
  if (info.logo == null) return null;
  try {
    return pw.MemoryImage(info.logo!);
  } catch (_) {
    return null;
  }
}

pw.Widget _firstHead(PaperInfo info, StudentPaper p, pw.Widget code) {
  pw.Widget field(String label, String value, {int flex = 1}) => pw.Expanded(
    flex: flex,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label.toUpperCase(), style: pw.TextStyle(fontSize: 7, color: _muted, letterSpacing: 0.6)),
        pw.SizedBox(height: 1.5),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _ink),
        ),
      ],
    ),
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6 * _mm),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      if (_logoOf(info) case final logo?) ...[pw.Image(logo, height: 9 * _mm, fit: pw.BoxFit.contain), pw.SizedBox(width: 2 * _mm)],
                      pw.Expanded(child: pw.Text(info.school, style: pw.TextStyle(fontSize: 9, color: _muted))),
                    ],
                  ),
                  pw.SizedBox(height: 1.5),
                  pw.Text(
                    info.title,
                    style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: _ink),
                  ),
                  pw.Text(
                    [info.subject, '${p.marks} marks', if (info.minutes != null) 'time: ${paperTime(info.minutes!)}', if (info.due != null) 'due ${info.due}'].join(' · '),
                    style: pw.TextStyle(fontSize: 9.5, color: _muted),
                  ),
                ],
              ),
            ),
            pw.Container(
              width: 22 * _mm,
              height: 13 * _mm,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _tone(0.3), width: 0.8),
                borderRadius: pw.BorderRadius.circular(1.5 * _mm),
              ),
              padding: const pw.EdgeInsets.all(1.5 * _mm),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('SCORE', style: pw.TextStyle(fontSize: 6.5, color: _muted, letterSpacing: 0.6)),
                  pw.Spacer(),
                  pw.Align(
                    alignment: pw.Alignment.bottomRight,
                    child: pw.Text('/ ${p.marks}', style: pw.TextStyle(fontSize: 10, color: _muted)),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 3 * _mm),
            code,
          ],
        ),
        pw.SizedBox(height: 4 * _mm),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4 * _mm, vertical: 3 * _mm),
          decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFF3F5F8), borderRadius: pw.BorderRadius.circular(2 * _mm)),
          child: pw.Row(children: [field('Name', p.name, flex: 3), field('Admission number', p.number, flex: 2), field('Class', p.klass, flex: 2)]),
        ),
        pw.SizedBox(height: 2.5 * _mm),
        pw.Text('Answer every question in the space under it. Do not write on the QR codes.', style: pw.TextStyle(fontSize: 8.5, color: _muted)),
      ],
    ),
  );
}

pw.Widget _runningHead(PaperInfo info, StudentPaper p, pw.Widget code) => pw.Container(
  height: pageQr,
  margin: const pw.EdgeInsets.only(bottom: 4 * _mm),
  child: pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(info.title, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink)),
            pw.Text('${p.name} · ${p.number}', style: pw.TextStyle(fontSize: 8.5, color: _muted)),
          ],
        ),
      ),
      code,
    ],
  ),
);

class _Renderer {
  _Renderer(this.store, [this.hand, this.compact = false]);
  final bool compact;
  final ContentStore store;
  final Hand? hand;
  final _tex = <String, TexImage?>{};
  final _img = <String, pw.Widget>{};

  // Formulas and images are made ahead (the pdf layout is synchronous).
  Future<void> prepare(List<StudentPaper> papers) async {
    final seen = <String>{};
    for (final p in papers) {
      for (final pq in p.questions) {
        if (!seen.add('${pq.id}/${pq.version}')) continue;
        final q = pq.q;
        final texts = [
          q.stem,
          for (final part in q.parts) ...[part.text, ...part.options],
        ];
        for (final t in texts) {
          for (final para in parseRich(t)) {
            for (final m in _maths(para)) {
              _tex.putIfAbsent(_k(m.tex, m.display), () => null);
              _tex[_k(m.tex, m.display)] = await texImage(m.tex, size: _fs, display: m.display);
            }
          }
        }
        for (final f in [...q.figures, for (final part in q.parts) ...part.figures]) {
          final m = q.media[f];
          if (m == null || pq.lesson == null || _img.containsKey(f)) continue;
          final b = await store.media(pq.lesson!, f);
          if (b == null) continue;
          _img[f] = await _image(m, b);
        }
      }
    }
  }

  static String _k(String tex, bool display) => '$display|$tex';

  Iterable<Maths> _maths(Para p) sync* {
    switch (p) {
      case TextPara t:
        yield* t.inlines.whereType<Maths>();
      case MathPara m:
        yield Maths(m.tex, display: true);
      case ListPara l:
        for (final it in l.items) {
          yield* it.whereType<Maths>();
        }
      case TablePara t:
        for (final c in t.head) {
          yield* c.whereType<Maths>();
        }
        for (final r in t.rows) {
          for (final c in r) {
            yield* c.whereType<Maths>();
          }
        }
    }
  }

  Future<pw.Widget> _image(Media m, Uint8List b) async {
    final maxW = (compact ? 100 : 120) * _mm, maxH = (compact ? 45 : 60) * _mm;
    if (m.isSvg) return pw.SvgImage(svg: String.fromCharCodes(b), width: maxW, height: maxH, fit: pw.BoxFit.contain);
    var bytes = b;
    if (!m.type.contains('png') && !m.type.contains('jpeg') && !m.type.contains('jpg')) {
      // WebP and GIF: decode to PNG first
      final codec = await ui.instantiateImageCodec(b);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      bytes = png!.buffer.asUint8List();
    }
    return pw.Image(pw.MemoryImage(bytes), width: maxW, height: maxH, fit: pw.BoxFit.contain);
  }

  List<pw.InlineSpan> _spans(List<Inline> xs, {double size = _fs}) => [
    for (final x in xs)
      switch (x) {
        Words w => pw.TextSpan(
          text: w.text,
          style: pw.TextStyle(fontSize: size, fontWeight: w.bold ? pw.FontWeight.bold : null, fontStyle: w.italic ? pw.FontStyle.italic : null),
        ),
        Maths m => _texSpan(m.tex, m.display, size),
      },
  ];

  pw.InlineSpan _texSpan(String tex, bool display, double size) {
    final t = _tex[_k(tex, display)];
    if (t == null)
      return pw.TextSpan(
        text: tex,
        style: pw.TextStyle(fontSize: size),
      );
    final k = size / _fs;
    return pw.WidgetSpan(
      child: pw.Image(pw.MemoryImage(t.png), width: t.width * k, height: t.height * k),
      baseline: -(t.height - t.baseline) * k,
    );
  }

  pw.Widget rich(String src, {double size = _fs}) {
    final paras = parseRich(src);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final (i, p) in paras.indexed)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: i == 0 ? 0 : 2 * _mm),
            child: switch (p) {
              TextPara t => pw.RichText(
                text: pw.TextSpan(
                  children: _spans(t.inlines, size: size),
                  style: pw.TextStyle(fontSize: size, color: _ink, lineSpacing: 2),
                ),
              ),
              MathPara m => pw.Center(
                child: pw.RichText(text: pw.TextSpan(children: [_texSpan(m.tex, true, size)])),
              ),
              ListPara l => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final (k, it) in l.items.indexed)
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.SizedBox(
                          width: 6 * _mm,
                          child: pw.Text(
                            l.ordered ? '${l.start + k}.' : '•',
                            style: pw.TextStyle(fontSize: size, color: _muted),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.RichText(
                            text: pw.TextSpan(
                              children: _spans(it, size: size),
                              style: pw.TextStyle(fontSize: size, color: _ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              TablePara t => pw.Table(
                border: pw.TableBorder.all(color: _tone(0.6), width: 0.5),
                defaultColumnWidth: const pw.IntrinsicColumnWidth(),
                children: [
                  pw.TableRow(children: [for (final c in t.head) _cell(c, size, bold: true)]),
                  for (final r in t.rows) pw.TableRow(children: [for (var k = 0; k < t.head.length; k++) _cell(k < r.length ? r[k] : const [], size)]),
                ],
              ),
            },
          ),
      ],
    );
  }

  pw.Widget _cell(List<Inline> xs, double size, {bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 2.5 * _mm, vertical: 1.5 * _mm),
    child: pw.RichText(
      text: pw.TextSpan(
        children: _spans(xs, size: size),
        style: pw.TextStyle(fontSize: size, color: _ink, fontWeight: bold ? pw.FontWeight.bold : null),
      ),
    ),
  );

  static const _indent = 8 * _mm;
  static const _qr = 11 * _mm;
  static const _qrCompact = 10 * _mm;

  /// Numbered question with its QR at the right; kept on one page (moved whole to the next).
  pw.Widget question(int n, PaperQuestion pq, {String? student}) {
    final q = pq.q;
    pw.Widget code(double size) => pw.BarcodeWidget.fromBytes(
      barcode: Barcode.qrCode(errorCorrectLevel: BarcodeQRCorrectionLevel.medium),
      data: questionCode(pq.id, pq.version),
      width: size,
      height: size,
      drawText: false,
    );
    final sz = compact ? 10.0 : _fs;
    final single = q.parts.length == 1 && q.parts.first.label == null;
    const width = 180.0 - _indent / _mm; // mm for the spaces
    pw.Widget marks(int m) => pw.Padding(
      padding: const pw.EdgeInsets.only(left: 3 * _mm),
      child: pw.Text('[$m]', style: pw.TextStyle(fontSize: compact ? 9 : 9.5, color: _muted)),
    );
    pw.Widget figures(List<String> ids) => pw.Column(
      children: [
        for (final f in ids)
          if (_img[f] != null)
            pw.Padding(
              padding: pw.EdgeInsets.only(top: (compact ? 1 : 2) * _mm),
              child: pw.Align(alignment: pw.Alignment.centerLeft, child: _img[f]!),
            ),
      ],
    );
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: (compact ? 3.5 : 7) * _mm),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Compact: the code is in front of the number. With answer spaces it is at the right (where the reader looks for it).
              if (compact) ...[code(_qrCompact), pw.SizedBox(width: 2 * _mm)],
              pw.SizedBox(
                width: _indent,
                child: pw.Text(
                  '$n.',
                  style: pw.TextStyle(fontSize: compact ? 10.5 : 12, fontWeight: pw.FontWeight.bold, color: _ink),
                ),
              ),
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
                if (pq.unreviewed) pw.Text('Not reviewed', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: const PdfColor(0.7, 0.2, 0.1))),
                rich(q.stem, size: sz),
              ])),
              if (single) marks(q.marks),
              if (!compact) ...[pw.SizedBox(width: 3 * _mm), code(_qr)],
            ],
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: _indent),
            child: figures(q.figures),
          ),
          for (final (pi, p) in q.parts.indexed)
            pw.Padding(
              padding: pw.EdgeInsets.only(left: _indent + (compact ? 0 : 0), top: (compact ? 1.5 : 3) * _mm),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  if (p.text.isNotEmpty || p.label != null)
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (p.label != null)
                          pw.SizedBox(
                            width: 7 * _mm,
                            child: pw.Text(
                              '(${p.label})',
                              style: pw.TextStyle(fontSize: sz, color: _ink),
                            ),
                          ),
                        pw.Expanded(child: rich(p.text, size: sz)),
                        if (!single) marks(p.marks),
                      ],
                    ),
                  figures(p.figures),
                  for (final (si, sp) in p.spaces.indexed)
                    if (sp.kind == 'choice')
                      pw.Stack(children: [
                        _choices(p, sz),
                        if (si == 0 && student != null && hand?.text(student, pq.id, pi) != null) pw.Positioned(right: 0, top: 0, child: pw.SizedBox(width: 24 * _mm, height: 9 * _mm, child: pw.Stack(children: [handWritten(hand!, hand!.text(student, pq.id, pi)!, 24, 9, '$student/${pq.id}/$pi')]))),
                      ])
                    else if (sp.kind != 'none' && !compact)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 2.5 * _mm),
                        child: _space(sp, width, words: si == 0 && student != null ? hand?.text(student, pq.id, pi) : null, key: '$student/${pq.id}/$pi'),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// A question in the marking scheme: wording, then each part's answer and rubric points.
  pw.Widget scheme(int n, PaperQuestion pq) {
    final q = pq.q;
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 5 * _mm),
      padding: const pw.EdgeInsets.all(3.5 * _mm),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _tone(0.7), width: 0.5),
        borderRadius: pw.BorderRadius.circular(2 * _mm),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: _indent,
                child: pw.Text(
                  '$n.',
                  style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink),
                ),
              ),
              pw.Expanded(child: rich(q.stem, size: 10)),
              pw.Text('[${q.marks}]', style: pw.TextStyle(fontSize: 9.5, color: _muted)),
            ],
          ),
          for (final p in q.parts)
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: _indent, top: 2.5 * _mm),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  if (p.label != null || p.text.isNotEmpty)
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (p.label != null)
                          pw.SizedBox(
                            width: 7 * _mm,
                            child: pw.Text('(${p.label})', style: pw.TextStyle(fontSize: 10, color: _ink)),
                          ),
                        pw.Expanded(child: rich(p.text, size: 10)),
                      ],
                    ),
                  pw.SizedBox(height: 1.5 * _mm),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(2.5 * _mm),
                    color: const PdfColor.fromInt(0xFFE7F6F3),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        if (p.answer != null) rich(p.answer is int && p.options.isNotEmpty ? '**Answer:** ${letter(p.answer as int)}' : '**Answer:** ${p.answer}', size: 10),
                        for (final x in p.rubric)
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 1.2 * _mm),
                            child: rich('**${x.marks}** · ${x.point}${x.accept.isEmpty ? '' : ' · also accept ${x.accept.join(', ')}'}', size: 10),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _choices(Part p, [double size = _fs]) => pw.Padding(
    padding: pw.EdgeInsets.only(top: (compact ? 0.5 : 2) * _mm),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final (i, o) in p.options.indexed)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: (compact ? 0.8 : 1.8) * _mm),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(
                  width: 5.5 * _mm,
                  height: 5.5 * _mm,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(color: _tone(0.25), width: 0.7),
                  ),
                  child: pw.Text(letter(i), style: pw.TextStyle(fontSize: 7.5, color: _tone(0.35))),
                ),
                pw.SizedBox(width: 3 * _mm),
                pw.Expanded(child: rich(o, size: size)),
              ],
            ),
          ),
      ],
    ),
  );

  pw.Widget _space(Space s, double width, {String? words, String? key}) {
    final shape = spaceShape(s, width);
    final texts = shape.prims.whereType<PText>().toList();
    return pw.SizedBox(
      width: width * _mm,
      height: shape.height * _mm,
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        children: [
          pw.Positioned.fill(
            child: pw.CustomPaint(
              size: PdfPoint(width * _mm, shape.height * _mm),
              painter: (g, size) {
                // pdf space: origin bottom-left; geometry: top-left
                double y(double v) => size.y - v * _mm;
                for (final p in shape.prims) {
                  switch (p) {
                    case PLine l:
                      g
                        ..setStrokeColor(_tone(l.tone))
                        ..setLineWidth(l.weight * _mm)
                        ..drawLine(l.x1 * _mm, y(l.y1), l.x2 * _mm, y(l.y2))
                        ..strokePath();
                    case PRect r:
                      g
                        ..setStrokeColor(_tone(r.tone))
                        ..setLineWidth(r.weight * _mm);
                      if (r.radius > 0) {
                        g.drawRRect(r.x * _mm, y(r.y + r.h), r.w * _mm, r.h * _mm, r.radius * _mm, r.radius * _mm);
                      } else {
                        g.drawRect(r.x * _mm, y(r.y + r.h), r.w * _mm, r.h * _mm);
                      }
                      g.strokePath();
                    case PCircle c:
                      g.drawEllipse(c.x * _mm, y(c.y), c.r * _mm, c.r * _mm);
                      if (c.weight >= c.r) {
                        g
                          ..setFillColor(_tone(c.tone))
                          ..fillPath();
                      } else {
                        g
                          ..setStrokeColor(_tone(c.tone))
                          ..setLineWidth(c.weight * _mm)
                          ..strokePath();
                      }
                    case PText _:
                      break;
                  }
                }
              },
            ),
          ),
          if (words != null && hand != null) handWritten(hand!, words, width, shape.height, key ?? words),
          for (final t in texts)
            pw.Positioned(
              left: t.centre || t.right ? null : t.x * _mm,
              top: t.y * _mm,
              child: t.centre
                  ? pw.Transform.translate(
                      offset: PdfPoint(t.x * _mm - (t.width ?? 30) * _mm / 2, 0),
                      child: pw.SizedBox(
                        width: (t.width ?? 30) * _mm,
                        child: pw.Text(t.text, textAlign: pw.TextAlign.center, maxLines: 1, style: _ts(t)),
                      ),
                    )
                  : t.right
                  ? pw.Transform.translate(
                      offset: PdfPoint(t.x * _mm - 40 * _mm, 0),
                      child: pw.SizedBox(
                        width: 40 * _mm,
                        child: pw.Text(t.text, textAlign: pw.TextAlign.right, maxLines: 1, style: _ts(t)),
                      ),
                    )
                  : pw.Text(t.text, maxLines: 1, style: _ts(t)),
            ),
        ],
      ),
    );
  }

  pw.TextStyle _ts(PText t) => pw.TextStyle(fontSize: t.size, color: const PdfColor.fromInt(0xFF3A4152), fontWeight: t.bold ? pw.FontWeight.bold : null);
}

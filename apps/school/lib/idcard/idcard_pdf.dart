// Student ID cards as a PDF at true size (85.6 x 54 mm), front and back side by side, four pairs to an A4 page with a small tick at each
// corner to cut by. The faces are drawn by the same code as on the screen, so a printed card looks as the digital one does.
// Built on the device, so it works offline.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show Ex, toast;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
// The package has no setting for the print window's scaling; the catalog's own dictionary takes it.
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/base.dart' show PdfDataType;
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/dict.dart' show PdfDict;
import 'package:pdf/widgets.dart' as pw;

import '../screens/classes_ui.dart' show OptionTile;
import '../ui/kit.dart' show done, openSheet;
import 'idcard_data.dart';
import 'idcard_faces.dart';

/// One face of a card as a PNG, 1026 px wide (about 300 dots to the inch at true size), drawn off screen.
Future<Uint8List> renderIdFace(
  IdCard card,
  IdSetting setting,
  IdSide side, {
  int? design,
  double width = 1026,
}) async {
  final height = width * idCardHigh / idCardWide;
  final size = Size(width, height);
  // Pictures must be decoded before the face is drawn, so they are in the image cache when the face asks for them.
  for (final bytes in [card.photo, card.logo]) {
    if (bytes == null) continue;
    final done = Completer<void>();
    final stream = MemoryImage(bytes).resolve(ImageConfiguration.empty);
    late ImageStreamListener l;
    l = ImageStreamListener(
      (_, _) => done.complete(),
      onError: (_, _) => done.complete(),
    );
    stream.addListener(l);
    await done.future;
    stream.removeListener(l);
  }
  final boundary = RenderRepaintBoundary();
  final view = RenderView(
    view: WidgetsBinding.instance.platformDispatcher.views.first,
    child: RenderPositionedBox(alignment: Alignment.center, child: boundary),
    configuration: ViewConfiguration(
      logicalConstraints: BoxConstraints.tight(size),
      physicalConstraints: BoxConstraints.tight(size),
      devicePixelRatio: 1,
    ),
  );
  final pipeline = PipelineOwner()..rootNode = view;
  view.prepareInitialFrame();
  final build = BuildOwner(focusManager: FocusManager());
  final root = RenderObjectToWidgetAdapter<RenderBox>(
    container: boundary,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: SizedBox(
          width: width,
          height: height,
          child: IdFace(
            card: card,
            setting: setting,
            design: design ?? setting.design,
            side: side,
          ),
        ),
      ),
    ),
  ).attachToRenderTree(build);
  build.buildScope(root);
  pipeline.flushLayout();
  pipeline.flushCompositingBits();
  pipeline.flushPaint();
  final image = await boundary.toImage(pixelRatio: 1);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  build.finalizeTree();
  return data!.buffer.asUint8List();
}

/// How the cards are laid on paper.
enum IdSheet {
  /// A4 pages, four cards to a page, each with its front and back side by side.
  pairs(
    'A4 sheet',
    'Each card with its front and back side by side, four to a page.',
  ),

  /// A4 pages for printing on both sides: fronts on one page, the matching backs, mirrored to line up, on the next.
  twoSided(
    'A4, both sides',
    'Fronts on one page, the matching backs on the next, for two-sided printing.',
  ),

  /// One page for each face, the page itself the size of a card.
  cardPrinter(
    'Card printer',
    'One page for each face, the page the size of a card.',
  );

  const IdSheet(this.label, this.note);
  final String label, note;
}

const _mm = PdfPageFormat.mm;

/// A card face on paper: exactly 85.60 x 53.98 mm.
final _cardW = idCardMmWide * _mm, _cardH = idCardMmHigh * _mm;

/// What the person is told to do before printing, and again when the file is saved.
const idPrintAdvice = 'Print at 100% (actual size)';

PdfColor get _cut => PdfColor.fromInt(0xFF9CA3AF);

/// One face on one page: which card and side, and where its top left corner is, in millimetres from the top left of the page.
typedef IdSlot = ({int page, int card, IdSide side, double x, double y});

/// The page size of a layout in millimetres: A4, or the card itself for a card printer.
(double, double) idSheetSize(IdSheet sheet) => sheet == IdSheet.cardPrinter
    ? (idCardMmWide, idCardMmHigh)
    : (210.0, 297.0);

const _idGapMm = 6.0, _idTopMm = 16.0;

/// Where every face of [cards] cards goes. The backs of a two-sided sheet are mirrored across the page, so that turned over along the long
/// edge each back lies behind its own front.
List<IdSlot> idSheetSlots(IdSheet sheet, int cards) {
  final out = <IdSlot>[];
  switch (sheet) {
    case IdSheet.cardPrinter:
      for (var i = 0; i < cards; i++) {
        out.add((page: 2 * i, card: i, side: IdSide.front, x: 0, y: 0));
        out.add((page: 2 * i + 1, card: i, side: IdSide.back, x: 0, y: 0));
      }
    case IdSheet.pairs:
      final left = (210 - 2 * idCardMmWide - _idGapMm) / 2;
      for (var i = 0; i < cards; i++) {
        final y = _idTopMm + (i % 4) * (idCardMmHigh + _idGapMm);
        out.add((page: i ~/ 4, card: i, side: IdSide.front, x: left, y: y));
        out.add((
          page: i ~/ 4,
          card: i,
          side: IdSide.back,
          x: left + idCardMmWide + _idGapMm,
          y: y,
        ));
      }
    case IdSheet.twoSided:
      final left = (210 - 2 * idCardMmWide - _idGapMm) / 2;
      for (var i = 0; i < cards; i++) {
        final onPage = i % 8,
            col = onPage % 2,
            y = _idTopMm + (onPage ~/ 2) * (idCardMmHigh + _idGapMm);
        out.add((
          page: 2 * (i ~/ 8),
          card: i,
          side: IdSide.front,
          x: left + col * (idCardMmWide + _idGapMm),
          y: y,
        ));
        out.add((
          page: 2 * (i ~/ 8) + 1,
          card: i,
          side: IdSide.back,
          x: left + (1 - col) * (idCardMmWide + _idGapMm),
          y: y,
        ));
      }
  }
  return out;
}

/// The PDF at true size. Whatever the layout, every card face is 85.60 x 53.98 mm and the file asks the printer not to scale it
/// (PrintScaling None). A4 pages carry a 50 mm ruler and "Print at 100% (actual size)" so a wrong print can be seen at once.
/// [compress] false writes the page contents as plain text.
Future<Uint8List> idCardPdf(
  List<IdCard> cards,
  IdSetting setting, {
  int? design,
  IdSheet sheet = IdSheet.pairs,
  bool compress = true,
}) async {
  final doc = pw.Document(
    title: 'Student ID cards',
    author: cards.isEmpty ? null : cards.first.school,
    compress: compress,
  );
  // The viewer's print window starts at "actual size" and does not shrink the page to fit.
  doc.document.catalog.params['/ViewerPreferences'] =
      PdfDict<PdfDataType>.values({'/PrintScaling': const PdfName('/None')});
  final images = <(pw.MemoryImage, pw.MemoryImage)>[];
  for (final c in cards) {
    images.add((
      pw.MemoryImage(
        await renderIdFace(c, setting, IdSide.front, design: design),
      ),
      pw.MemoryImage(
        await renderIdFace(c, setting, IdSide.back, design: design),
      ),
    ));
  }
  final slots = idSheetSlots(sheet, cards.length);
  final (wMm, hMm) = idSheetSize(sheet);
  final format = PdfPageFormat(wMm * _mm, hMm * _mm, marginAll: 0);
  final pages = slots.isEmpty
      ? 0
      : slots.map((s) => s.page).reduce((a, b) => a > b ? a : b) + 1;
  for (var p = 0; p < pages; p++) {
    final here = [
      for (final s in slots)
        if (s.page == p) s,
    ];
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: [
            for (final s in here)
              ..._placed(
                s.side == IdSide.front ? images[s.card].$1 : images[s.card].$2,
                s.x * _mm,
                s.y * _mm,
                ticks: sheet != IdSheet.cardPrinter,
              ),
            if (sheet != IdSheet.cardPrinter) ..._ruler(),
          ],
        ),
      ),
    );
  }
  if (pages == 0)
    doc.addPage(
      pw.Page(pageFormat: PdfPageFormat.a4, build: (_) => pw.SizedBox()),
    );
  return doc.save();
}

/// One face at [x], [y] from the top left of the page, with a short cutting tick at each corner outside it.
List<pw.Widget> _placed(
  pw.MemoryImage img,
  double x,
  double y, {
  bool ticks = true,
}) => [
  pw.Positioned(
    left: x,
    top: y,
    child: pw.Image(img, width: _cardW, height: _cardH, fit: pw.BoxFit.fill),
  ),
  if (ticks)
    for (final (dx, dy) in const [
      (0.0, 0.0),
      (1.0, 0.0),
      (0.0, 1.0),
      (1.0, 1.0),
    ])
      pw.Positioned(
        left: x + dx * _cardW + (dx == 0 ? -3.5 * _mm : 0.5 * _mm),
        top: y + dy * _cardH + (dy == 0 ? -3.5 * _mm : 0.5 * _mm),
        child: pw.SizedBox(
          width: 3 * _mm,
          height: 3 * _mm,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              canvas
                ..setStrokeColor(_cut)
                ..setLineWidth(0.4)
                ..moveTo(dx == 0 ? size.x : 0, dy == 0 ? 0 : size.y)
                ..lineTo(dx == 0 ? size.x : 0, dy == 0 ? size.y : 0)
                ..strokePath();
            },
          ),
        ),
      ),
];

/// A 50 mm line with its end marks, and the words that say how to print.
List<pw.Widget> _ruler() {
  final left = (PdfPageFormat.a4.width - 50 * _mm) / 2,
      y = PdfPageFormat.a4.height - 24 * _mm;
  return [
    pw.Positioned(
      left: left,
      top: y,
      child: pw.SizedBox(
        width: 50 * _mm,
        height: 3 * _mm,
        child: pw.CustomPaint(
          painter: (canvas, size) {
            canvas
              ..setStrokeColor(PdfColors.black)
              ..setLineWidth(0.6)
              ..moveTo(0, size.y / 2)
              ..lineTo(size.x, size.y / 2)
              ..moveTo(0, 0)
              ..lineTo(0, size.y)
              ..moveTo(size.x, 0)
              ..lineTo(size.x, size.y)
              ..strokePath();
          },
        ),
      ),
    ),
    pw.Positioned(
      left: 0,
      right: 0,
      top: y + 4.5 * _mm,
      child: pw.Center(
        child: pw.Text(
          '50 mm   -   $idPrintAdvice',
          style: const pw.TextStyle(fontSize: 9),
        ),
      ),
    ),
  ];
}

/// Makes the PDF and lets the person keep it (a save dialog, or the share sheet of the device). Asks first how it is laid out.
Future<void> saveIdCards(
  BuildContext context,
  List<IdCard> cards,
  IdSetting setting, {
  required String name,
  IdSheet? sheet,
  Future<String?> Function(String fileName, Uint8List bytes)? saver,
}) async {
  if (cards.isEmpty) return toast('There are no students to print.');
  final chosen = sheet ?? await _chooseSheet(context, cards.length);
  if (chosen == null) return;
  try {
    final bytes = await idCardPdf(cards, setting, sheet: chosen);
    final file = cards.length == 1
        ? 'ID ${cards.first.name}'
        : 'ID cards $name';
    final fileName = '${file.replaceAll(RegExp(r'[^A-Za-z0-9 _.-]'), '')}.pdf';
    final path = saver != null
        ? await saver(fileName, bytes)
        : await FilePicker.platform.saveFile(
            dialogTitle: 'Save the ID cards',
            fileName: fileName,
            type: FileType.custom,
            allowedExtensions: const ['pdf'],
            bytes: bytes,
          );
    if (path != null)
      done(
        '${cards.length == 1 ? 'Saved the card as a PDF.' : 'Saved ${cards.length} cards as a PDF.'} $idPrintAdvice.',
      );
  } catch (_) {
    toast('Could not make the PDF. Try again.');
  }
}

Future<IdSheet?> _chooseSheet(
  BuildContext context,
  int count,
) => openSheet<IdSheet>(
  context,
  title: 'How to print',
  builder: (c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final s in IdSheet.values)
        OptionTile(
          title: s.label,
          meta: s.note,
          on: false,
          onTap: () => Navigator.of(c).pop(s),
        ),
      const SizedBox(height: 8),
      Text(
        'Every card is printed at its real size, 85.60 x 53.98 mm. In the print window choose $idPrintAdvice.',
        style: Ex.text(size: 13, color: Ex.muted),
      ),
    ],
  ),
);

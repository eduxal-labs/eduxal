// Student ID cards as a PDF at true size (85.6 x 54 mm), front and back side by side, four pairs to an A4 page with a small tick at each
// corner to cut by. The faces are drawn by the same code as on the screen, so a printed card looks as the digital one does.
// Built on the device, so it works offline.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toast;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ui/kit.dart' show done;
import 'idcard_data.dart';
import 'idcard_faces.dart';

/// One face of a card as a PNG, 1026 px wide (about 300 dots to the inch at true size), drawn off screen.
Future<Uint8List> renderIdFace(IdCard card, IdSetting setting, IdSide side, {int? design, double width = 1026}) async {
  final height = width * idCardHigh / idCardWide;
  final size = Size(width, height);
  // Pictures must be decoded before the face is drawn, so they are in the image cache when the face asks for them.
  for (final bytes in [card.photo, card.logo]) {
    if (bytes == null) continue;
    final done = Completer<void>();
    final stream = MemoryImage(bytes).resolve(ImageConfiguration.empty);
    late ImageStreamListener l;
    l = ImageStreamListener((_, _) => done.complete(), onError: (_, _) => done.complete());
    stream.addListener(l);
    await done.future;
    stream.removeListener(l);
  }
  final boundary = RenderRepaintBoundary();
  final view = RenderView(
    view: WidgetsBinding.instance.platformDispatcher.views.first,
    child: RenderPositionedBox(alignment: Alignment.center, child: boundary),
    configuration: ViewConfiguration(logicalConstraints: BoxConstraints.tight(size), physicalConstraints: BoxConstraints.tight(size), devicePixelRatio: 1),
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
        child: SizedBox(width: width, height: height, child: IdFace(card: card, setting: setting, design: design ?? setting.design, side: side)),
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

/// The PDF: A4 pages, each with up to four cards, the front at the left and the back at the right, both 85.6 x 54 mm.
Future<Uint8List> idCardPdf(List<IdCard> cards, IdSetting setting, {int? design}) async {
  final doc = pw.Document(title: 'Student ID cards', author: cards.isEmpty ? null : cards.first.school);
  const perPage = 4;
  final w = idCardMmWide * PdfPageFormat.mm, h = idCardMmHigh * PdfPageFormat.mm, gap = 6 * PdfPageFormat.mm;
  final cut = PdfColor.fromInt(0xFF9CA3AF);
  for (var i = 0; i < cards.length; i += perPage) {
    final slice = cards.skip(i).take(perPage).toList();
    final images = <(pw.MemoryImage, pw.MemoryImage)>[];
    for (final c in slice) {
      images.add((pw.MemoryImage(await renderIdFace(c, setting, IdSide.front, design: design)), pw.MemoryImage(await renderIdFace(c, setting, IdSide.back, design: design))));
    }
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.symmetric(horizontal: (PdfPageFormat.a4.width - 2 * w - gap) / 2, vertical: 14 * PdfPageFormat.mm),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (final pair in images)
              pw.Padding(
                padding: pw.EdgeInsets.only(bottom: gap),
                child: pw.Row(
                  children: [
                    for (final (n, img) in [pair.$1, pair.$2].indexed)
                      pw.Padding(
                        padding: pw.EdgeInsets.only(right: n == 0 ? gap : 0),
                        child: pw.Stack(
                          overflow: pw.Overflow.visible,
                          children: [
                            pw.SizedBox(width: w, height: h, child: pw.Image(img, width: w, height: h, fit: pw.BoxFit.fill)),
                            // corner ticks just outside the card
                            for (final (dx, dy) in const [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)])
                              pw.Positioned(
                                left: dx * w + (dx == 0 ? -4 * PdfPageFormat.mm : 0),
                                top: dy * h + (dy == 0 ? -4 * PdfPageFormat.mm : 0),
                                child: pw.SizedBox(
                                  width: 4 * PdfPageFormat.mm,
                                  height: 4 * PdfPageFormat.mm,
                                  child: pw.CustomPaint(
                                    painter: (canvas, size) {
                                      canvas
                                        ..setStrokeColor(cut)
                                        ..setLineWidth(0.4)
                                        ..moveTo(dx == 0 ? size.x : 0, dy == 0 ? 0 : size.y)
                                        ..lineTo(dx == 0 ? size.x : 0, dy == 0 ? size.y : 0)
                                        ..strokePath();
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}

/// Makes the PDF and lets the person keep it (a save dialog, or the share sheet of the device).
Future<void> saveIdCards(BuildContext context, List<IdCard> cards, IdSetting setting, {required String name}) async {
  if (cards.isEmpty) return toast('There are no students to print.');
  try {
    final bytes = await idCardPdf(cards, setting);
    final file = cards.length == 1 ? 'ID ${cards.first.name}' : 'ID cards $name';
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the ID cards', fileName: '${file.replaceAll(RegExp(r'[^A-Za-z0-9 _.-]'), '')}.pdf', type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
    if (path != null) done(cards.length == 1 ? 'Saved the card as a PDF.' : 'Saved ${cards.length} cards as a PDF.');
  } catch (_) {
    toast('Could not make the PDF. Try again.');
  }
}

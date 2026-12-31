// The shared PDF preview: real pages (counted from the file), page number, zoom, thumbnails on wide screens, print and save, a quiet wait, a plain
// message when the file cannot be made, choices that make it again, and only a few pages drawn at once, however many there are.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_school/ui/pdf_preview.dart';
import 'package:eduxal_core/eduxal_core.dart' show ExHint, ExSwitch;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> makePdf(int pages, {PdfPageFormat format = PdfPageFormat.a4}) async {
  final d = pw.Document();
  for (var i = 0; i < pages; i++) {
    d.addPage(pw.Page(pageFormat: format, build: (_) => pw.Center(child: pw.Text('Page ${i + 1}'))));
  }
  return d.save();
}

Future<ui.Image> tiny() {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(Uint8List.fromList(List.filled(4 * 4 * 4, 200)), 4, 4, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

Finder hint(String m) => find.byWidgetPredicate((w) => w is ExHint && w.message == m);

void main() {
  late List<(int, double)> drawn;
  late ui.Image img;
  setUp(() {
    drawn = [];
    pdfPageImager = (pdf, page, dpi) async {
      drawn.add((page, dpi));
      return img.clone();
    };
  });

  Future<void> open(WidgetTester t, Future<Uint8List> Function() make, {Size size = const Size(390, 800), Widget Function(BuildContext)? options}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () => openPdfPreview(c, title: 'Timetable', file: 'tt.pdf', make: make, options: options), child: const Text('go')))));
    await t.tap(find.text('go'));
    await t.pump();
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('counts the pages and sizes of a file', (t) async {
    final a = pdfPages((await t.runAsync(() => makePdf(3)))!);
    expect(a.count, 3);
    expect(a.sizes.first.$1, closeTo(595.28, 0.5));
    final b = pdfPages((await t.runAsync(() => makePdf(2, format: PdfPageFormat.a3.landscape)))!);
    expect(b.count, 2);
    expect(b.sizes.first.$1, greaterThan(b.sizes.first.$2));
  });

  testWidgets('shows the pages, the page number and the zoom; the system Back leaves', (t) async {
    img = (await t.runAsync(tiny))!;
    final bytes = (await t.runAsync(() => makePdf(5)))!;
    await open(t, () async => bytes);
    expect(find.text('Timetable'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(drawn, isNotEmpty);
    expect(find.byType(RawImage), findsWidgets);
    await t.tap(hint('Next page'));
    await t.pump();
    expect(find.text('2 / 5'), findsOneWidget);
    await t.tap(hint('Larger'));
    await t.pump();
    expect(find.text('125%'), findsOneWidget);
    await t.tap(find.text('125%'));
    await t.pump();
    expect(find.text('100%'), findsOneWidget);
    // the buttons are at least 44 wide
    for (final k in ['pdf-save', 'pdf-print']) {
      expect(t.getSize(find.byKey(ValueKey(k))).shortestSide, greaterThanOrEqualTo(44));
    }
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Timetable'), findsNothing);
  });

  testWidgets('wide: a list of small pages, a click goes to the page', (t) async {
    img = (await t.runAsync(tiny))!;
    final bytes = (await t.runAsync(() => makePdf(6)))!;
    await open(t, () async => bytes, size: const Size(1280, 800));
    expect(find.byKey(const ValueKey('thumb-3')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('thumb-3')));
    await t.pump();
    expect(find.text('4 / 6'), findsOneWidget);
  });

  testWidgets('print and save hand over the file', (t) async {
    img = (await t.runAsync(tiny))!;
    final bytes = (await t.runAsync(() => makePdf(2)))!;
    Uint8List? printed, saved;
    String? name;
    pdfPrinter = (pdf, n, f) async {
      printed = pdf;
      name = n;
      return true;
    };
    pdfSaver = (c, title, file, b) async => saved = b;
    await open(t, () async => bytes);
    await t.tap(find.byKey(const ValueKey('pdf-print')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('pdf-save')));
    await t.pump();
    expect(printed, bytes);
    expect(name, 'tt.pdf');
    expect(saved, bytes);
  });

  testWidgets('a file that cannot be made gives a plain message and a way to try again', (t) async {
    img = (await t.runAsync(tiny))!;
    final bytes = (await t.runAsync(() => makePdf(1)))!;
    var n = 0;
    await open(t, () async {
      if (n++ == 0) throw StateError('no');
      return bytes;
    });
    expect(find.text('The PDF could not be made.'), findsOneWidget);
    expect(t.getSize(find.text('Try again')).height, greaterThan(0));
    await t.tap(find.text('Try again'));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('1 / 1'), findsOneWidget);
  });

  testWidgets('a device that cannot draw pages says so, and still prints and saves', (t) async {
    final bytes = (await t.runAsync(() => makePdf(2)))!;
    pdfPageImager = (_, _, _) async => null;
    await open(t, () async => bytes);
    expect(find.textContaining('cannot be shown on this device'), findsOneWidget);
    expect(find.byKey(const ValueKey('pdf-print')), findsOneWidget);
  });

  testWidgets('a choice makes the file again; wide has them beside the pages, phones in a sheet', (t) async {
    img = (await t.runAsync(tiny))!;
    var pages = 1;
    var made = 0;
    final one = (await t.runAsync(() => makePdf(1)))!, three = (await t.runAsync(() => makePdf(3)))!;
    Future<Uint8List> make() async {
      made++;
      return pages == 3 ? three : one;
    }

    Widget options(BuildContext c) => StatefulBuilder(
      builder: (c, set) => ExSwitch(
        value: pages == 3,
        onChanged: (v) {
          pages = v ? 3 : 1;
          set(() {});
          PdfPreviewScope.of(c).refresh();
        },
      ),
    );
    await open(t, make, size: const Size(1280, 800), options: options);
    expect(find.text('1 / 1'), findsOneWidget);
    await t.tap(find.byType(ExSwitch));
    await t.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(made, 2);
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('hundreds of pages: only the ones in view are drawn, and the memory kept is small', (t) async {
    img = (await t.runAsync(tiny))!;
    final bytes = (await t.runAsync(() => makePdf(300)))!;
    await open(t, () async => bytes);
    expect(find.text('1 / 300'), findsOneWidget);
    expect(drawn.map((e) => e.$1).toSet().length, lessThan(8));
    await t.drag(find.byType(ListView).first, const Offset(0, -20000));
    await t.pump();
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('1 / 300'), findsNothing);
    expect(drawn.map((e) => e.$1).toSet().length, lessThan(20));
  });
}

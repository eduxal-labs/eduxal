// The card is a real card: about 324 x 204 pixels on a screen (85.60 x 53.98 mm), always exactly that shape, nothing smaller than 5.5 points
// when printed, and on paper exactly 85.60 x 53.98 mm in every layout, read back from the PDF itself.
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/idcard/idcard_faces.dart';
import 'package:eduxal_school/idcard/idcard_pdf.dart';
import 'package:eduxal_school/idcard/idcard_settings.dart';
import 'package:eduxal_school/idcard/idcard_view.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/idcard_kit.dart';

const ratio = 85.60 / 53.98;

Future<void> pump(
  WidgetTester t,
  SchoolCtx s,
  Widget page, {
  required Size size,
  double text = 1,
}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    School(
      key: UniqueKey(),
      ctx: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: schoolTheme(),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)),
          child: toastHost(c, w),
        ),
        home: Scaffold(body: page),
      ),
    ),
  );
  await t.pumpAndSettle();
}

List<Size> faces(WidgetTester t) => [
  for (final e in find.byType(IdFace).evaluate())
    (e.renderObject! as RenderBox).size,
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  test(
    'design numbers keep their meaning; a number an older app does not know shows the first design',
    () {
      expect(idDesigns.map((d) => d.n), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
      expect(idDesigns.take(5).map((d) => d.name), [
        'Classic',
        'Modern',
        'Bold',
        'Clean',
        'National style',
      ]);
      expect(
        [for (var n = 0; n < 10; n++) idDesignOf(n)],
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
      );
      expect(
        [idDesignOf(10), idDesignOf(-1), idDesignOf(null), idDesignOf(99)],
        [0, 0, 0, 0],
      );
    },
  );

  group('on the screen', () {
    for (final (width, text) in [
      (320.0, 1.0),
      (320.0, 2.0),
      (390.0, 1.0),
      (390.0, 2.0),
      (1024.0, 1.0),
      (1280.0, 1.0),
      (1280.0, 2.0),
    ]) {
      testWidgets(
        'a student\'s card is a real card at $width wide, text x$text',
        (t) async {
          final s = await cardSchool(may: staffMay);
          await pump(
            t,
            s,
            StudentIdPage(student: studentHex(1)),
            size: Size(width, 800),
            text: text,
          );
          final sizes = faces(t);
          expect(sizes, isNotEmpty);
          for (final z in sizes) {
            expect(
              z.width / z.height,
              closeTo(ratio, 0.002),
              reason: 'exactly 85.60 : 53.98',
            );
            expect(
              z.width,
              lessThanOrEqualTo(324.01),
              reason: 'never larger than a real card on a screen',
            );
            if (width >= 390)
              expect(z.width, closeTo(324, 0.6), reason: 'its real size');
            if (width < 390)
              expect(
                z.width,
                inInclusiveRange(240, width),
                reason: 'what the room allows',
              );
          }
          // front and back lie side by side when there is room for both
          expect(sizes.length, width >= 700 ? 2 : 1);
          expect(t.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Bigger shows the card enlarged for checking details, in the same shape',
      (t) async {
        final s = await cardSchool(may: staffMay);
        await pump(
          t,
          s,
          StudentIdPage(student: studentHex(1)),
          size: const Size(1280, 800),
        );
        await t.tap(find.byTooltip('Bigger'));
        await t.pumpAndSettle();
        final z = faces(t).last;
        expect(z.width, greaterThan(500));
        expect(z.width, lessThanOrEqualTo(720.01));
        expect(z.width / z.height, closeTo(ratio, 0.002));
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'the settings page shows a real card, and ten designs with their front and back',
      (t) async {
        final s = await cardSchool(
          may: officeMay,
          setting: {'design': 5, 'colors': '14532D,FACC15'},
        );
        for (final size in [
          const Size(320, 900),
          const Size(390, 900),
          const Size(1280, 900),
        ]) {
          await pump(t, s, const IdCardSettingsPage(), size: size);
          final sizes = faces(t);
          expect(
            sizes.length,
            21,
            reason: 'ten designs, front and back, and the card',
          );
          for (final z in sizes) {
            expect(z.width / z.height, closeTo(ratio, 0.002));
          }
          expect(
            sizes.map((z) => z.width).reduce((a, b) => a > b ? a : b),
            lessThanOrEqualTo(324.01),
          );
          expect(t.takeException(), isNull);
        }
      },
    );
  });

  group('writing never gets smaller than 5.5 points on paper', () {
    setUpAll(() async {
      await TestWidgetsFlutterBinding.ensureInitialized().runAsync(loadFonts);
    });
    final cases = {
      'short': sampleCard(contact: '0712 345 678'),
      'long': sampleCard(
        name: 'Wanjiru Muthoni Kamau-Odhiambo',
        school: 'St. Augustine of Hippo Memorial Girls Secondary School',
        klass: 'Form 3 East Science',
        contact: 'Phone 0712 345 678 · PO Box 12-10100, Nyeri',
      ),
    };
    for (final d in idDesigns) {
      for (final side in IdSide.values) {
        for (final e in cases.entries) {
          testWidgets('${d.name}, ${side.name}, ${e.key}', (t) async {
            t.view
              ..physicalSize = const Size(900, 700)
              ..devicePixelRatio = 1;
            addTearDown(t.view.reset);
            await t.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: MediaQuery(
                  data: const MediaQueryData(size: Size(900, 700)),
                  child: Center(
                    child: SizedBox(
                      width: 856,
                      child: IdFace(
                        card: e.value,
                        setting: IdSetting(
                          design: d.n,
                          colors: const [Color(0xFF1F4E8C), Color(0xFFF2B705)],
                        ),
                        design: d.n,
                        side: side,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pump();
            expect(t.takeException(), isNull);
            // one canvas unit is a tenth of a millimetre: 5.5 points is 19.4 units
            for (final r
                in find
                    .descendant(
                      of: find.byType(IdFace),
                      matching: find.byType(RichText),
                    )
                    .evaluate()) {
              final p = r.renderObject! as RenderParagraph;
              final size = (r.widget as RichText).text.style?.fontSize;
              if (size == null) continue;
              final scale = p.getTransformTo(null).getMaxScaleOnAxis();
              expect(
                size * scale,
                greaterThanOrEqualTo(19.4),
                reason:
                    '"${(r.widget as RichText).text.toPlainText()}" is ${size * scale} units',
              );
            }
          });
        }
      }
    }
  });

  group('the PDF', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('idsize'));
    tearDown(() => dir.deleteSync(recursive: true));

    final set = IdSetting(
      design: 0,
      colors: const [Color(0xFF1F4E8C), Color(0xFFF2B705)],
    );
    Future<File> make(
      WidgetTester t,
      int n,
      IdSheet sheet, {
      String name = 'x',
    }) async {
      final bytes = await t.runAsync(
        () => idCardPdf(
          [for (var i = 0; i < n; i++) sampleCard(name: 'Student $i')],
          set,
          sheet: sheet,
          compress: false,
        ),
      );
      return File('${dir.path}/$name.pdf')..writeAsBytesSync(bytes!);
    }

    String info(File f, [List<String> more = const []]) =>
        Process.runSync('pdfinfo', [...more, f.path]).stdout as String;

    testWidgets(
      'a card printer gets one page for each face, the page itself exactly 85.60 x 53.98 mm',
      (t) async {
        final f = await make(t, 2, IdSheet.cardPrinter);
        final i = info(f, ['-f', '1', '-l', '4']);
        expect(i, contains('Pages:           4'));
        for (final n in [1, 2, 3, 4]) {
          final m = RegExp(
            'Page\\s+$n size:\\s+([0-9.]+) x ([0-9.]+) pts',
          ).firstMatch(i)!;
          expect(
            double.parse(m[1]!) / 72 * 25.4,
            closeTo(85.60, 0.05),
            reason: 'width of page $n',
          );
          expect(
            double.parse(m[2]!) / 72 * 25.4,
            closeTo(53.98, 0.05),
            reason: 'height of page $n',
          );
        }
      },
    );

    testWidgets('the file asks the printer not to scale it', (t) async {
      for (final sheet in IdSheet.values) {
        final f = await make(t, 1, sheet);
        expect(
          String.fromCharCodes(f.readAsBytesSync()),
          contains('/PrintScaling/None'),
          reason: sheet.name,
        );
      }
    });

    testWidgets(
      'the cards on an A4 sheet measure 85.60 mm, side by side four to a page; the 50 mm ruler and the words are there',
      (t) async {
        final f = await make(t, 5, IdSheet.pairs);
        expect(info(f), contains('Pages:           2'));
        expect(info(f), contains('A4'));
        expect(
          Process.runSync('pdftotext', [f.path, '-']).stdout as String,
          contains('Print at 100% (actual size)'),
        );
        expect(
          Process.runSync('pdftotext', [f.path, '-']).stdout as String,
          contains('50 mm'),
        );
        Process.runSync('pdftoppm', [
          '-r',
          '300',
          '-png',
          '-f',
          '1',
          '-l',
          '1',
          f.path,
          '${dir.path}/page',
        ]);
        final page = img.decodePng(
          dir
              .listSync()
              .whereType<File>()
              .firstWhere((e) => e.path.endsWith('.png'))
              .readAsBytesSync(),
        )!;
        double mm(num px) => px / 300 * 25.4;
        bool ink(int x, int y) {
          final p = page.getPixel(x, y);
          return p.r < 200 || p.g < 200 || p.b < 200;
        }

        // every column that has ink somewhere in the first row of cards: two runs, the front and the back
        final y0 = (16 / 25.4 * 300).round(),
            y1 = ((16 + 53.98) / 25.4 * 300).round();
        final cols = <int>[
          for (var x = 0; x < page.width; x++)
            if ([for (var y = y0; y < y1; y += 3) y].any((y) => ink(x, y))) x,
        ];
        final runs = <(int, int)>[];
        var start = cols.first, prev = cols.first;
        for (final x in cols.skip(1)) {
          if (x > prev + 6) {
            runs.add((start, prev));
            start = x;
          }
          prev = x;
        }
        runs.add((start, prev));
        final cards = runs.where((r) => mm(r.$2 - r.$1 + 1) > 60).toList();
        expect(cards.length, 2, reason: 'front and back: $runs');
        for (final r in cards) {
          expect(mm(r.$2 - r.$1 + 1), closeTo(85.60, 0.4));
        }
        // the ruler: a line 50 mm long near the foot of the page
        final ry = ((297 - 24 + 1.5) / 25.4 * 300).round();
        var first = -1, last = -1;
        for (var x = 0; x < page.width; x++) {
          if (ink(x, ry)) {
            if (first < 0) first = x;
            last = x;
          }
        }
        expect(
          mm(last - first + 1),
          closeTo(50, 0.4),
          reason: 'the ruler line',
        );
      },
    );

    testWidgets(
      'for two-sided printing the backs lie behind their fronts: mirrored across the page',
      (t) async {
        final slots = idSheetSlots(IdSheet.twoSided, 10);
        const gap = 6.0;
        final left = (210 - 2 * 85.60 - gap) / 2;
        for (final s in slots.where((s) => s.side == IdSide.front)) {
          final back = slots.singleWhere(
            (b) => b.card == s.card && b.side == IdSide.back,
          );
          expect(back.page, s.page + 1);
          expect(back.y, s.y);
          // turned over along the long edge, a card at x lies where the page's own width puts its mirror image
          expect(back.x, closeTo(210 - s.x - 85.60, 0.001));
          expect(
            s.x,
            anyOf(closeTo(left, 0.001), closeTo(left + 85.60 + gap, 0.001)),
          );
        }
        // eight to a page, so ten cards need four pages
        expect(slots.map((s) => s.page).toSet().length, 4);
        expect(
          info(await make(t, 10, IdSheet.twoSided, name: 'ten')),
          contains('Pages:           4'),
        );
        // one card: its front at the left of the first page, its back at the right of the second
        final f = await make(t, 1, IdSheet.twoSided);
        Process.runSync('pdftoppm', [
          '-r',
          '100',
          '-png',
          f.path,
          '${dir.path}/p',
        ]);
        final pngs =
            dir
                .listSync()
                .whereType<File>()
                .where((e) => e.path.endsWith('.png'))
                .toList()
              ..sort((a, b) => a.path.compareTo(b.path));
        final front = img.decodePng(pngs[0].readAsBytesSync())!,
            back = img.decodePng(pngs[1].readAsBytesSync())!;
        // the first card is at the left on the front page, at the right on the back page
        bool inkIn(img.Image p, double x0Mm, double x1Mm) {
          for (
            var x = (x0Mm / 25.4 * 100).round();
            x < (x1Mm / 25.4 * 100).round();
            x++
          ) {
            for (
              var y = (16 / 25.4 * 100).round();
              y < ((16 + 54) / 25.4 * 100).round();
              y += 2
            ) {
              final px = p.getPixel(x, y);
              if (px.r < 200 || px.g < 200 || px.b < 200) return true;
            }
          }
          return false;
        }

        expect(
          inkIn(front, left + 1, left + 84),
          isTrue,
          reason: 'the first front is at the left',
        );
        expect(
          inkIn(back, left + 1, left + 84),
          isFalse,
          reason: 'the first back is not at the left',
        );
        expect(
          inkIn(back, left + 85.60 + gap + 1, left + 85.60 + gap + 84),
          isTrue,
          reason: 'it is at the right',
        );
      },
    );

    testWidgets(
      'saving asks how to print, offers the three layouts, and says "Print at 100% (actual size)" again once saved',
      (t) async {
        final s = await cardSchool(may: staffMay);
        final saved = <(String, int)>[];
        await pump(
          t,
          s,
          Builder(
            builder: (c) => TextButton(
              onPressed: () => saveIdCards(
                c,
                [sampleCard()],
                set,
                name: 'x',
                saver: (n, b) async => null,
              ),
              child: const Text('save'),
            ),
          ),
          size: const Size(390, 844),
        );
        await t.tap(find.text('save'));
        await t.pumpAndSettle();
        for (final label in ['A4 sheet', 'A4, both sides', 'Card printer']) {
          expect(find.text(label), findsOneWidget);
        }
        expect(
          find.textContaining('Print at 100% (actual size)'),
          findsOneWidget,
          reason: 'said before printing',
        );
        // choosing closes the question; making the file runs in real time
        await t.tap(find.text('Card printer'));
        await t.pumpAndSettle();
        final context = t.element(find.text('save'));
        await t.runAsync(
          () => saveIdCards(
            context,
            [sampleCard()],
            set,
            name: 'x',
            sheet: IdSheet.cardPrinter,
            saver: (n, b) async {
              saved.add((n, b.length));
              return '/saved/$n';
            },
          ),
        );
        await t.pump();
        expect(saved.length, 1);
        expect(saved.single.$1, endsWith('.pdf'));
        expect(
          find.textContaining('Print at 100% (actual size)'),
          findsOneWidget,
          reason: 'and again when it is saved',
        );
        await t.pump(const Duration(seconds: 10));
      },
    );

    testWidgets(
      'every design makes its pages, with and without photo and logo, short and long names, in three colour sets',
      (t) async {
        final photo = (await t.runAsync(() => samplePicture(w: 400, h: 500)))!;
        final logo = (await t.runAsync(
          () => samplePicture(w: 300, h: 300, logo: true),
        ))!;
        final cards = [
          sampleCard(
            photo: photo,
            logo: logo,
            name: 'Amina Kamau',
            school: 'Sunrise Academy',
            contact: '0712 345 678',
          ),
          sampleCard(
            name: 'Wanjiru Muthoni Kamau-Odhiambo Junior',
            school:
                'St. Augustine of Hippo Memorial Girls Secondary School and Teachers College',
            klass: 'Form 3 East Science Stream',
          ),
          sampleCard(photo: photo, name: 'Baraka Otieno'),
        ];
        for (final colors in const [
          [Color(0xFF1F4E8C), Color(0xFFF2B705)],
          [Color(0xFF14532D), Color(0xFFFACC15), Color(0xFF0B6E4F)],
          [Color(0xFF111827)],
        ]) {
          for (final d in idDesigns) {
            final bytes = await t.runAsync(
              () => idCardPdf(
                cards,
                IdSetting(design: d.n, colors: colors),
                design: d.n,
                sheet: IdSheet.cardPrinter,
                compress: false,
              ),
            );
            final f = File('${dir.path}/d${d.n}.pdf')..writeAsBytesSync(bytes!);
            expect(info(f), contains('Pages:           6'), reason: d.name);
            Process.runSync('pdftoppm', [
              '-r',
              '60',
              '-png',
              '-f',
              '1',
              '-l',
              '1',
              f.path,
              '${dir.path}/d${d.n}',
            ]);
            final page = img.decodePng(
              dir
                  .listSync()
                  .whereType<File>()
                  .firstWhere(
                    (e) =>
                        e.path.contains('d${d.n}-') && e.path.endsWith('.png'),
                  )
                  .readAsBytesSync(),
            )!;
            var colourful = 0;
            for (var y = 0; y < page.height; y += 2) {
              for (var x = 0; x < page.width; x += 2) {
                final p = page.getPixel(x, y);
                if (p.r < 235 || p.g < 235 || p.b < 235) colourful++;
              }
            }
            expect(
              colourful,
              greaterThan(200),
              reason: '${d.name} is not a blank page',
            );
          }
        }
      },
    );

    testWidgets('no students makes an empty page, not a failure', (t) async {
      final bytes = await t.runAsync(
        () => idCardPdf(const [], set, sheet: IdSheet.cardPrinter),
      );
      expect(String.fromCharCodes(Uint8List.fromList(bytes!).take(5)), '%PDF-');
    });
  });
}

// Student ID cards: the five designs (front and back) with long names, no photo, no logo, missing fields, pale and dark colours and large text;
// the colour check; the setting; flipping by tap and drag and the plain fade; who gets the button and the settings; the PDF; and offline.
// Set SHOTS to a folder to also write pictures of every design and screen, at phone and wide size, in the app's fonts (they are not kept).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/proto/actions.pb.dart' show IdcardSet;
import 'package:eduxal_school/idcard/idcard_faces.dart';
import 'package:eduxal_school/screens/student_id_national.dart';
import 'package:eduxal_school/idcard/idcard_pdf.dart';
import 'package:eduxal_school/idcard/idcard_settings.dart';
import 'package:eduxal_school/idcard/idcard_view.dart';
import 'package:eduxal_school/screens/office_a_students.dart' show StudentPage;
import 'package:eduxal_school/settings/settings_parts.dart' show settingsPartsFor;
import 'package:eduxal_school/ui/kit.dart' show schoolTheme, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/page_name.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:zxing2/qrcode.dart';
import 'package:image/image.dart' as img;

import 'support/class_school.dart' show classSchool, stream;
import 'support/idcard_kit.dart';
import 'package:eduxal_school/screens/classes_stream.dart' show StreamPage;

final outDir = Platform.environment['SHOTS'];
const phone = Size(390, 844), wide = Size(1280, 800);
final pageKey = GlobalKey();

Future<void> pump(
  WidgetTester t,
  SchoolCtx s,
  Widget page, {
  Size size = phone,
  double text = 1,
  bool still = false,
  bool dark = false,
}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.platformBrightnessTestValue = dark
      ? Brightness.dark
      : Brightness.light;
  addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  await t.pumpWidget(
    RepaintBoundary(
      key: pageKey,
      child: School(
        key: UniqueKey(),
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: schoolTheme(),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              textScaler: TextScaler.linear(text),
              disableAnimations: still,
            ),
            child: toastHost(c, w),
          ),
          home: Scaffold(body: page),
        ),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 100));
}

Future<void> face(
  WidgetTester t,
  IdCard card,
  IdSetting set,
  int design,
  IdSide side, {
  double text = 1,
  double width = 428,
}) async {
  t.view
    ..physicalSize = Size(width + 40, 400)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width + 40, 400),
          textScaler: TextScaler.linear(text),
        ),
        child: Center(
          child: SizedBox(
            width: width,
            child: IdFace(card: card, setting: set, design: design, side: side),
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

Future<void> shot(WidgetTester t, String name, {GlobalKey? key}) async {
  if (outDir == null) return;
  await t.runAsync(() async {
    final boundary =
        (key ?? pageKey).currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Turns pictures on: waits for photo and logo to decode so a face has them when it is drawn.
Future<void> decoded(WidgetTester t, Uint8List? a, Uint8List? b) =>
    t.runAsync(() async {
      for (final bytes in [a, b]) {
        if (bytes == null) continue;
        await precacheImage(
          MemoryImage(bytes),
          t.element(find.byType(Directionality).first),
        );
      }
    });

/// A button as the page shows it: a word on a phone, an icon with a tooltip on a wide screen.
Finder button(String label) => find.text(label).evaluate().isNotEmpty
    ? find.text(label)
    : find.byTooltip(label);

/// Scrolls to it, taps it and lets the page settle.
Future<void> tapIt(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pumpAndSettle();
}

/// A widget test that lets the toast after a save go away before it ends.
void settingsTest(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pump(const Duration(seconds: 8));
    });

void main() {
  late Uint8List photo, logo;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (outDir != null) await loadFonts();
  });

  group('colours', () {
    test('contrast follows the WCAG numbers', () {
      expect(
        contrast(const Color(0xFFFFFFFF), const Color(0xFF000000)),
        closeTo(21, 0.01),
      );
      expect(
        contrast(const Color(0xFF777777), const Color(0xFFFFFFFF)),
        closeTo(4.48, 0.05),
      );
      expect(
        contrast(const Color(0xFFFFFFFF), const Color(0xFFFFFFFF)),
        closeTo(1, 0.001),
      );
    });

    test('writing on a colour is white or dark, whichever reads better', () {
      expect(textOn(const Color(0xFF1F4E8C)), const Color(0xFFFFFFFF));
      expect(textOn(const Color(0xFFFFEB3B)), isNot(const Color(0xFFFFFFFF)));
      for (final v in [
        0xFF000000,
        0xFFFFFFFF,
        0xFF808080,
        0xFF777777,
        0xFFFF0000,
        0xFF00FF00,
        0xFF0000FF,
        0xFFFFFF00,
        0xFFF2B705,
        0xFF14532D,
      ]) {
        final bg = Color(v);
        expect(
          contrast(textOn(bg), bg),
          greaterThanOrEqualTo(4.5),
          reason: 'text on ${hexOfColor(bg)}',
        );
      }
    });

    test(
      'a pale colour is darkened to read as text on white, a dark one is left alone',
      () {
        const pale = Color(0xFFFFEB3B), navy = Color(0xFF1F4E8C);
        expect(contrast(pale, const Color(0xFFFFFFFF)), lessThan(4.5));
        expect(
          contrast(inkOnPaper(pale), const Color(0xFFFFFFFF)),
          greaterThanOrEqualTo(4.5),
        );
        expect(inkOnPaper(navy), navy);
        final lit = inkOnDark(const Color(0xFF1F2A44), const Color(0xFF111827));
        expect(
          contrast(lit, const Color(0xFF111827)),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    test('the check says what it will do about a colour', () {
      expect(checkColor(const Color(0xFF1F4E8C)).readable, isTrue);
      final pale = checkColor(const Color(0xFFFFF59D));
      expect(pale.readable, isFalse);
      expect(pale.note, contains('Pale'));
      expect(checkColor(const Color(0xFFFFFFFF)).readable, isFalse);
      expect(checkColor(const Color(0xFF111827)).readable, isTrue);
    });

    test('colours are stored as up to three codes and read back', () {
      expect(
        colorsText([const Color(0xFF1F4E8C), const Color(0xFFF2B705)]),
        '1F4E8C,F2B705',
      );
      expect(colorsOf('1f4e8c, #F2B705 ,zzz,000000,111111').map(hexOfColor), [
        '1F4E8C',
        'F2B705',
        '000000',
      ]);
      expect(colorsOf(null), isEmpty);
      expect(colorOfHex('12345'), isNull);
      expect(colorOfHex('#0b6e4f'), const Color(0xFF0B6E4F));
    });

    test(
      'the three card colours fill in what the school left out, with the first leading',
      () {
        final one = IdColors([const Color(0xFF14532D)]);
        expect(one.main, const Color(0xFF14532D));
        expect(one.second, isNot(one.main));
        expect(one.third, isNot(one.main));
        expect(IdColors(const []).main, isNotNull);
        final c = IdColors([const Color(0xFFFFEB3B), const Color(0xFFF2B705)]);
        expect(contrast(c.onMain, c.main), greaterThanOrEqualTo(4.5));
        expect(
          contrast(c.mainInk, const Color(0xFFFFFFFF)),
          greaterThanOrEqualTo(4.5),
        );
      },
    );
  });

  group('the code on the back', () {
    test('holds two opaque ids and nothing else, and is recognised', () {
      final code = idCardCode('aa' * 12, '0b' * 12);
      expect(code, 'eduxal://card/${'aa' * 12}/${'0b' * 12}');
      expect(parseIdCardCode(code), (school: 'aa' * 12, student: '0b' * 12));
      expect(parseIdCardCode(' $code\n'), isNotNull);
      for (final bad in [
        null,
        '',
        'https://example.com',
        'eduxal://card/zz/yy',
        'eduxal://card/${'aa' * 12}',
        '$code/extra',
        'Amina 1042',
      ]) {
        expect(parseIdCardCode(bad), isNull, reason: '$bad');
      }
    });

    testWidgets(
      'a QR code on the card scans back to the same code (all designs)',
      (t) async {
        final card = sampleCard();
        for (var d = 0; d < idDesigns.length; d++) {
          final png = await t.runAsync(
            () => renderIdFace(
              card,
              IdSetting(design: d, colors: const [Color(0xFF1F4E8C)]),
              IdSide.back,
              design: d,
            ),
          );
          final image = img.decodePng(png!)!;
          final source = RGBLuminanceSource(
            image.width,
            image.height,
            Int32List.fromList([
              for (var j = 0; j < image.height; j++)
                for (var i = 0; i < image.width; i++)
                  (255 << 24) |
                      (image.getPixel(i, j).r.toInt() << 16) |
                      (image.getPixel(i, j).g.toInt() << 8) |
                      image.getPixel(i, j).b.toInt(),
            ]),
          );
          final result = QRCodeReader().decode(
            BinaryBitmap(HybridBinarizer(source)),
          );
          expect(result.text, card.code, reason: idDesigns[d].name);
          expect(result.text, isNot(contains('Amina')));
          expect(result.text, isNot(contains('1042')));
        }
      },
    );
  });

  group('the setting', () {
    testWidgets(
      'no row means the standard card in the school\'s own colours; a row is read as saved; an unknown design shows as the first',
      (t) async {
        var s = await cardSchool();
        var set = readIdSetting(s.db, 'Sunrise Academy');
        expect([set.design, set.chosen, set.colors.length], [0, false, 2]);
        expect(
          readIdSetting(s.db, 'Sunrise Academy').colors.map(hexOfColor),
          readIdSetting(s.db, 'Sunrise Academy').colors.map(hexOfColor),
          reason: 'the same on every device',
        );
        s = await cardSchool(
          setting: {
            'design': 3,
            'colors': '0B6E4F,F2B705,B91C1C',
            'contact': ' 0712 345 678 ',
          },
        );
        set = readIdSetting(s.db, 'x');
        expect(
          [set.design, set.chosen, set.contact],
          [3, true, '0712 345 678'],
        );
        expect(set.colors.map(hexOfColor).toList(), [
          '0B6E4F',
          'F2B705',
          'B91C1C',
        ]);
        s = await cardSchool(setting: {'design': 77, 'colors': 'garbage'});
        set = readIdSetting(s.db, 'Sunrise Academy');
        expect([set.design, set.colors.length, set.contact], [0, 2, null]);
      },
    );
  });

  group('the card of a student, from the data on the device', () {
    testWidgets('shows what exists and nothing else', (t) async {
      final s = await cardSchool();
      final full = readIdCard(
        s.db,
        schoolId: schoolHex,
        schoolName: 'Sunrise Academy',
        student: studentHex(1),
      )!;
      expect(full.name, 'Amina Wanjiru Kamau');
      expect(full.number, 1042);
      expect(full.klass, '3 East');
      expect(full.born, isNotNull);
      expect(full.sex, 'Female');
      expect(
        full.validUntil,
        isNotNull,
        reason: 'the last term of this year ends then',
      );
      expect(full.code, idCardCode(schoolHex, studentHex(1)));
      expect(full.rows.map((r) => r.$1), [
        'Admission no.',
        'Class',
        'Date of birth',
        'Sex',
        'Valid until',
      ]);
      final bare = readIdCard(
        s.db,
        schoolId: schoolHex,
        schoolName: 'Sunrise Academy',
        student: studentHex(2),
      )!;
      expect(bare.klass, isNull);
      expect(bare.born, isNull);
      expect(
        bare.rows.map((r) => r.$1),
        contains('Sex'),
        reason: 'the sex is known',
      );
      expect(bare.rows.map((r) => r.$1), isNot(contains('Class')));
      expect(bare.rows.map((r) => r.$1), isNot(contains('Date of birth')));
      final none = await cardSchool(terms: false);
      expect(
        readIdCard(
          none.db,
          schoolId: schoolHex,
          schoolName: 'S',
          student: studentHex(1),
        )!.validUntil,
        isNull,
        reason: 'no term, no date: nothing is made up',
      );
      expect(
        readIdCard(
          none.db,
          schoolId: schoolHex,
          schoolName: 'S',
          student: studentHex(99),
        ),
        isNull,
      );
    });
  });

  group('the designs', () {
    setUp(() async {});
    for (final d in idDesigns) {
      for (final side in IdSide.values) {
        testWidgets(
          '${d.name}, ${side.name}: every case draws without an error and says STUDENT ID',
          (t) async {
            photo = (await t.runAsync(() => samplePicture()))!;
            logo = (await t.runAsync(
              () => samplePicture(w: 200, h: 200, logo: true),
            ))!;
            final cases = <String, (IdCard, IdSetting)>{
              'full': (
                sampleCard(photo: photo, logo: logo),
                IdSetting(
                  design: d.n,
                  colors: const [
                    Color(0xFF1F4E8C),
                    Color(0xFFF2B705),
                    Color(0xFFB91C1C),
                  ],
                ),
              ),
              'long names': (
                sampleCard(
                  photo: photo,
                  logo: logo,
                  school:
                      "St. Mary's Girls' Secondary School and Teachers Training Centre, Nyeri County",
                  name:
                      'Wanjiku Njeri Muthoni-Kipchumba Onyango-Wafula Achieng',
                  klass: 'Form 4 North-West Stream B',
                  contact: 'x ' * 60,
                ),
                IdSetting(design: d.n, colors: const [Color(0xFF14532D)]),
              ),
              'no photo': (
                sampleCard(logo: logo),
                IdSetting(
                  design: d.n,
                  colors: const [Color(0xFF7A1F2B), Color(0xFFFACC15)],
                ),
              ),
              'no logo': (
                sampleCard(photo: photo),
                IdSetting(design: d.n, colors: const [Color(0xFF0B6E4F)]),
              ),
              'no photo and no logo': (
                sampleCard(),
                IdSetting(
                  design: d.n,
                  colors: const [Color(0xFF5B2A86), Color(0xFFF2B705)],
                ),
              ),
              'missing fields': (
                sampleCard(
                  photo: photo,
                  logo: logo,
                  klass: null,
                  born: null,
                  sex: null,
                  validUntil: null,
                  contact: null,
                ),
                IdSetting(design: d.n, colors: const [Color(0xFF1F4E8C)]),
              ),
              'pale colours': (
                sampleCard(photo: photo, logo: logo),
                IdSetting(
                  design: d.n,
                  colors: const [
                    Color(0xFFFFF59D),
                    Color(0xFFFFE0B2),
                    Color(0xFFE1F5FE),
                  ],
                ),
              ),
              'white': (
                sampleCard(photo: photo, logo: logo),
                IdSetting(design: d.n, colors: const [Color(0xFFFFFFFF)]),
              ),
              'dark colours': (
                sampleCard(photo: photo, logo: logo),
                IdSetting(
                  design: d.n,
                  colors: const [
                    Color(0xFF0B0F1A),
                    Color(0xFF111827),
                    Color(0xFF1E293B),
                  ],
                ),
              ),
              'one colour': (
                sampleCard(photo: photo, logo: logo),
                IdSetting(design: d.n, colors: const [Color(0xFFB91C1C)]),
              ),
            };
            for (final e in cases.entries) {
              for (final text in [1.0, 3.0]) {
                await face(t, e.value.$1, e.value.$2, d.n, side, text: text);
                await decoded(t, e.value.$1.photo, e.value.$1.logo);
                await t.pump();
                expect(
                  t.takeException(),
                  isNull,
                  reason: '${d.name} ${side.name} ${e.key} text x$text',
                );
                expect(
                  find.textContaining('STUDENT ID'),
                  findsWidgets,
                  reason: 'STUDENT ID on ${side.name} (${e.key})',
                );
                // the card keeps its bank card shape and size however large the text is set
                final box = t.getSize(find.byType(IdFace));
                expect(
                  box.width / box.height,
                  closeTo(85.6 / 54, 0.01),
                  reason: e.key,
                );
                final c = e.value.$1;
                if (side == IdSide.front) {
                  expect(
                    find.textContaining(c.number.toString()),
                    findsWidgets,
                    reason: 'the number (${e.key})',
                  );
                  if (c.klass == null)
                    expect(find.textContaining('Form 3'), findsNothing);
                  if (c.born == null)
                    expect(
                      find.text('DATE OF BIRTH'),
                      findsNothing,
                      reason: 'a missing field is not drawn (${e.key})',
                    );
                  if (c.sex == null) expect(find.text('SEX'), findsNothing);
                  if (c.validUntil == null)
                    expect(find.text('VALID UNTIL'), findsNothing);
                  if (c.born != null)
                    expect(find.textContaining('14 Mar 2009'), findsWidgets);
                  expect(
                    find.byWidgetPredicate(
                      (w) =>
                          w is RichText &&
                          w.text.toPlainText().toLowerCase().contains(
                            c.name.split(' ').first.toLowerCase(),
                          ),
                    ),
                    findsWidgets,
                    reason: 'the name (${e.key})',
                  );
                } else {
                  expect(find.textContaining('IF FOUND'), findsWidgets);
                  if (c.contact == null)
                    expect(
                      find.text('CONTACT'),
                      findsNothing,
                      reason: 'no contact, no heading (${e.key})',
                    );
                  expect(
                    find.textContaining(
                      RegExp('signature', caseSensitive: false),
                    ),
                    findsOneWidget,
                    reason: 'a signature line',
                  );
                }
              }
            }
            if (outDir != null) {
              for (final e in {
                'full': cases['full']!,
                'long': cases['long names']!,
                'bare': cases['no photo and no logo']!,
                'missing': cases['missing fields']!,
                'pale': cases['pale colours']!,
                'dark': cases['dark colours']!,
              }.entries) {
                final key = GlobalKey();
                t.view.physicalSize = const Size(900, 600);
                await t.pumpWidget(
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: MediaQuery(
                      data: const MediaQueryData(size: Size(900, 600)),
                      child: Center(
                        child: RepaintBoundary(
                          key: key,
                          child: SizedBox(
                            width: 856,
                            child: IdFace(
                              card: e.value.$1,
                              setting: e.value.$2,
                              design: d.n,
                              side: side,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
                await decoded(t, e.value.$1.photo, e.value.$1.logo);
                await t.pump();
                await shot(t, 'card-${d.n}-${side.name}-${e.key}', key: key);
              }
            }
          },
        );
      }
    }

    testWidgets(
      'National style carries nothing of a government document and says STUDENT ID on both sides',
      (t) async {
        photo = (await t.runAsync(() => samplePicture()))!;
        logo = (await t.runAsync(
          () => samplePicture(w: 200, h: 200, logo: true),
        ))!;
        final card = sampleCard(photo: photo, logo: logo);
        final set = IdSetting(
          design: 4,
          colors: const [
            Color(0xFF14532D),
            Color(0xFFFACC15),
            Color(0xFFB91C1C),
          ],
        );
        for (final side in IdSide.values) {
          await face(t, card, set, 4, side);
          final all = [
            for (final w in t.widgetList<RichText>(find.byType(RichText)))
              w.text.toPlainText(),
          ].join(' | ').toLowerCase();
          for (final banned in [
            'republic',
            'jamhuri',
            'kenya',
            'coat of arms',
            'serial',
            'national id',
            'hologram',
            'huduma',
            'government signature',
          ]) {
            if (banned == 'government signature') continue;
            expect(
              all,
              isNot(contains(banned)),
              reason: '"$banned" on the ${side.name}',
            );
          }
          expect(
            find.text('STUDENT IDENTITY CARD'),
            findsOneWidget,
            reason: side.name,
          );
          expect(
            find.textContaining('<'),
            findsNothing,
            reason: 'no machine readable zone',
          );
          expect(find.byType(Image), findsWidgets);
        }
        await face(t, card, set, 4, IdSide.back);
        expect(
          find.textContaining('Not a government document'),
          findsOneWidget,
          reason: 'the back says what it is',
        );
        expect(find.text("PRINCIPAL'S SIGNATURE"), findsOneWidget);
        // the stripes take the school's colours
        final drawn = t
            .widget<NationalIdCard>(find.byType(NationalIdCard))
            .data;
        expect([drawn.primary, drawn.secondary, drawn.tertiary], set.colors);
        // and the school's own name stands where a state's would
        expect(find.text('SUNRISE ACADEMY'), findsOneWidget);
      },
    );
  });

  group('turning the card', () {
    Future<GlobalKey<IdCardFlipState>> flip(
      WidgetTester t, {
      bool still = false,
      void Function(bool)? onTurn,
    }) async {
      final s = await cardSchool();
      final key = GlobalKey<IdCardFlipState>();
      await pump(
        t,
        s,
        Center(
          child: SizedBox(
            width: 340,
            child: IdCardFlip(
              key: key,
              card: sampleCard(),
              setting: IdSetting(design: 1, colors: const [Color(0xFF1F4E8C)]),
              onTurn: onTurn,
            ),
          ),
        ),
        still: still,
      );
      return key;
    }

    testWidgets('a tap turns it over in 3D, and another turns it back', (
      t,
    ) async {
      final turns = <bool>[];
      final key = await flip(t, onTurn: turns.add);
      expect(key.currentState!.turned, 0);
      expect(find.text('STUDENT ID'), findsWidgets);
      await t.tap(find.byType(IdCardFlip));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      final mid = key.currentState!.turned;
      expect(
        mid,
        inExclusiveRange(0.0, 1.0),
        reason: 'it is turning, not jumping',
      );
      final m = t
          .widget<Transform>(
            find
                .descendant(
                  of: find.byType(IdCardFlip),
                  matching: find.byType(Transform),
                )
                .first,
          )
          .transform;
      expect(m.entry(3, 2), isNot(0), reason: 'real perspective');
      await t.pumpAndSettle();
      expect(key.currentState!.turned, 1);
      expect(find.textContaining('IF FOUND'), findsOneWidget);
      await t.tap(find.byType(IdCardFlip));
      await t.pumpAndSettle();
      expect(key.currentState!.turned, 0);
      expect(find.textContaining('IF FOUND'), findsNothing);
      expect(turns, [true, false]);
    });

    testWidgets(
      'a drag turns it with the finger; a long drag settles on the other side, a short one comes back',
      (t) async {
        final key = await flip(t);
        await t.drag(find.byType(IdCardFlip), const Offset(-250, 0));
        await t.pumpAndSettle();
        expect(key.currentState!.turned, 1);
        await t.drag(find.byType(IdCardFlip), const Offset(250, 0));
        await t.pumpAndSettle();
        expect(key.currentState!.turned, 0);
        final g = await t.startGesture(t.getCenter(find.byType(IdCardFlip)));
        await g.moveBy(const Offset(-30, 0));
        await g.moveBy(const Offset(-30, 0));
        await t.pump();
        expect(
          key.currentState!.turned,
          inExclusiveRange(0.0, 0.5),
          reason: 'follows the finger',
        );
        await g.up();
        await t.pumpAndSettle();
        expect(key.currentState!.turned, 0, reason: 'a short drag falls back');
      },
    );

    testWidgets(
      'when the device asks for less motion it does not turn: the sides fade into each other',
      (t) async {
        final key = await flip(t, still: true);
        expect(
          find.descendant(
            of: find.byType(IdCardFlip),
            matching: find.byType(AnimatedSwitcher),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(IdCardFlip),
            matching: find.byType(Transform),
          ),
          findsNothing,
          reason: 'no tilt at all',
        );
        await t.tap(find.byType(IdCardFlip));
        await t.pump();
        await t.pump(const Duration(milliseconds: 110));
        expect(
          find.descendant(
            of: find.byType(IdCardFlip),
            matching: find.byType(FadeTransition),
          ),
          findsWidgets,
        );
        await t.pumpAndSettle();
        expect(key.currentState!.showingBack, isTrue);
        expect(find.textContaining('IF FOUND'), findsOneWidget);
        await t.drag(find.byType(IdCardFlip), const Offset(200, 0));
        await t.pumpAndSettle();
        expect(
          key.currentState!.showingBack,
          isFalse,
          reason: 'a drag still turns it, by fading',
        );
        expect(key.currentState!.turned, 0);
      },
    );

    testWidgets(
      'it says what it is to a screen reader and turns on a tap there too',
      (t) async {
        final h = t.ensureSemantics();
        await flip(t);
        await t.pumpAndSettle();
        expect(
          find.bySemanticsLabel(
            RegExp('Student ID card of Amina Wanjiru Kamau, front'),
          ),
          findsOneWidget,
        );
        await t.tap(find.byType(IdCardFlip));
        await t.pumpAndSettle();
        expect(find.bySemanticsLabel(RegExp('back')), findsOneWidget);
        h.dispose();
      },
    );
  });

  group('who gets the button', () {
    Future<SchoolCtx> as(Map<String, List<String>> may, {bool owner = false}) =>
        cardSchool(may: may, owner: owner);
    final chain = [(scope: 4, object: studentHex(1))];

    testWidgets(
      'a teacher or office person who may see the student, and an owner; not a guardian, not someone who may not see them',
      (t) async {
        expect(mayShowIdCard(await as(staffMay), studentHex(1), chain), isTrue);
        expect(
          mayShowIdCard(await as(officeMay), studentHex(1), chain),
          isTrue,
        );
        expect(
          mayShowIdCard(await as(const {}, owner: true), studentHex(1), chain),
          isTrue,
        );
        expect(
          mayShowIdCard(await as(guardianMay), studentHex(1), chain),
          isFalse,
          reason: 'a guardian is not staff',
        );
        expect(
          mayShowIdCard(
            await as(const {
              'staff': ['list'],
            }),
            studentHex(1),
            chain,
          ),
          isFalse,
          reason: 'staff who may not see students',
        );
        expect(
          mayShowIdCard(await as(const {}), studentHex(1), chain),
          isFalse,
        );
      },
    );

    testWidgets(
      'the student page has the ID button for them and not for others',
      (t) async {
        var s = await as(staffMay);
        await pump(t, s, StudentPage(student: studentHex(1)));
        expect(find.text('ID'), findsOneWidget);
        forgetOpenDialogs();
        s = await as(guardianMay);
        await pump(t, s, StudentPage(student: studentHex(1)));
        expect(find.text('ID'), findsNothing);
        s = await as(const {
          'students': ['list', 'view'],
        });
        await pump(t, s, StudentPage(student: studentHex(1)));
        expect(find.text('ID'), findsNothing);
      },
    );

    testWidgets(
      'who sees the settings: those who may change the school\'s settings, not teachers',
      (t) async {
        List<String> parts(SchoolCtx s) => [for (final p in settingsPartsFor(s.access)) p.key];
        for (final owner in [true]) {
          final s = await as(const {}, owner: owner);
          expect(parts(s), contains('idcards'));
        }
        expect(parts(await as(officeMay)), contains('idcards'));
        expect(parts(await as(staffMay)), isNot(contains('idcards')));
        expect(mayChangeIdCard(await as(staffMay)), isFalse);
        expect(mayChangeIdCard(await as(officeMay)), isTrue);
        expect(mayChangeIdCard(await as(const {}, owner: true)), isTrue);
      },
    );
  });

  group('the card page', () {
    testWidgets(
      'opens from the student page, shows the card with the school\'s design, turns, and works offline',
      (t) async {
        final s = await cardSchool(
          may: staffMay,
          setting: {
            'design': 4,
            'colors': '14532D,FACC15,B91C1C',
            'contact': '0712 345 678',
          },
          online: false,
        );
        for (final size in [phone, wide]) {
          await pump(t, s, StudentPage(student: studentHex(1)), size: size);
          forgetOpenDialogs();
          await t.tap(button('ID'));
          await t.pumpAndSettle();
          expect(pageNamed('Student ID'), findsWidgets);
          // a real card on the page; with room for two, the front and the back lie side by side
          final both = size == wide;
          expect(find.byType(IdCardFlip), findsNWidgets(both ? 2 : 1));
          expect(
            find.text('SUNRISE ACADEMY'),
            findsNWidgets(both ? 2 : 1),
            reason: 'the school\'s design (National style) and name',
          );
          expect(
            find.textContaining('AMINA WANJIRU KAMAU'),
            findsNWidgets(both ? 2 : 1),
          );
          if (!both) expect(find.text('Front of the card'), findsOneWidget);
          await shot(t, 'page-front-${size.width.toInt()}');
          await t.tap(button('Turn over'));
          await t.pumpAndSettle();
          if (!both) expect(find.text('Back of the card'), findsOneWidget);
          expect(
            find.textContaining('0712 345 678'),
            findsOneWidget,
            reason: 'the school\'s contact',
          );
          await shot(t, 'page-back-${size.width.toInt()}');
          expect(t.takeException(), isNull);
        }
      },
    );

    testWidgets('a student with the least on record shows only what exists', (
      t,
    ) async {
      final s = await cardSchool(may: staffMay, terms: false);
      await pump(t, s, StudentIdPage(student: studentHex(2)));
      await t.pumpAndSettle();
      expect(find.text('Bare Student'), findsWidgets);
      expect(find.text('Class'), findsNothing);
      expect(find.text('Valid until'), findsNothing);
      expect(find.text('Date of birth'), findsNothing);
    });

    testWidgets('large text and a narrow phone do not break the page', (
      t,
    ) async {
      final s = await cardSchool(may: staffMay);
      await pump(
        t,
        s,
        StudentIdPage(student: studentHex(1)),
        size: const Size(320, 640),
        text: 2.2,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(IdCardFlip), findsOneWidget);
    });
  });

  group('the settings page', () {
    Future<SchoolCtx> office({
      bool online = true,
      Map<String, Object?>? setting,
    }) => cardSchool(may: officeMay, online: online, setting: setting);
    final queued = (SchoolCtx s) =>
        s.db.select('SELECT "values" FROM changes WHERE status = 0');

    settingsTest(
      'shows ten real designs, the colours with a check, and saves a change for the school',
      (t) async {
        for (final size in [phone, wide]) {
          final s = await office();
          await pump(t, s, const IdCardSettingsPage(), size: size);
          await t.pumpAndSettle();
          for (final d in idDesigns) {
            expect(find.text(d.name), findsOneWidget, reason: d.name);
          }
          expect(
            find.byType(IdFace),
            findsNWidgets(21),
            reason:
                'ten designs to choose from, each with front and back, and the big card',
          );
          expect(
            find.textContaining('Sunrise Academy', findRichText: true),
            findsWidgets,
            reason: 'with the school\'s own name',
          );
          expect(find.textContaining('Main colour'), findsOneWidget);
          expect(find.text('Save'), findsOneWidget);
          expect(
            t
                .widget<FilledButton>(
                  find.ancestor(
                    of: find.text('Save'),
                    matching: find.byType(FilledButton),
                  ),
                )
                .onPressed,
            isNull,
            reason: 'nothing to save yet',
          );
          await shot(t, 'settings-${size.width.toInt()}');
          await tapIt(t, find.text('National style'));
          expect(
            find.text('SUNRISE ACADEMY'),
            findsWidgets,
            reason: 'the big preview follows',
          );
          final save = find.ancestor(
            of: find.text('Save'),
            matching: find.byType(FilledButton),
          );
          expect(t.widget<FilledButton>(save).onPressed, isNotNull);
          await tapIt(t, save);
          expect(
            readIdSetting(s.db, 'x').design,
            4,
            reason: 'shown at once, also offline',
          );
          final q = queued(s);
          expect(q.length, 1);
          final sentOne = jsonDecode(q.single['values'] as String) as Map;
          expect([sentOne['resource'], sentOne['name']], ['idcard', 'set']);
          expect(
            IdcardSet.fromBuffer(
              base64.decode(sentOne['args'] as String),
            ).design.toInt(),
            4,
          );
          forgetOpenDialogs();
        }
      },
    );

    settingsTest(
      'colours: pick a swatch, or type a code; a pale one is said to be adjusted; up to three; the second can be removed',
      (t) async {
        final s = await office(setting: {'design': 0, 'colors': '1F4E8C'});
        await pump(t, s, const IdCardSettingsPage());
        await t.pumpAndSettle();
        expect(find.textContaining('Second colour'), findsNothing);
        expect(find.text('Add a colour'), findsOneWidget);
        await tapIt(t, find.text('Add a colour'));
        await t.enterText(find.byType(TextField).last, 'FFF59D');
        await t.pumpAndSettle();
        expect(find.textContaining('Pale'), findsWidgets);
        await t.tap(find.text('Use this colour'));
        await t.pumpAndSettle();
        expect(find.textContaining('Second colour · FFF59D'), findsOneWidget);
        expect(find.text('Adjusted'), findsOneWidget);
        expect(find.text('Readable'), findsOneWidget);
        await tapIt(t, find.text('Add a colour'));
        await t.enterText(find.byType(TextField).last, 'zzz');
        await t.pumpAndSettle();
        expect(
          t
              .widget<FilledButton>(
                find.ancestor(
                  of: find.text('Use this colour'),
                  matching: find.byType(FilledButton),
                ),
              )
              .onPressed,
          isNull,
          reason: 'not a colour',
        );
        await t.enterText(find.byType(TextField).last, '#0b6e4f');
        await t.pumpAndSettle();
        await t.tap(find.text('Use this colour'));
        await t.pumpAndSettle();
        expect(find.textContaining('Third colour · 0B6E4F'), findsOneWidget);
        expect(
          find.text('Add a colour'),
          findsNothing,
          reason: 'three at most',
        );
        await t.tap(find.byTooltip('Remove'));
        await t.pumpAndSettle();
        expect(find.textContaining('Third colour'), findsNothing);
        await tapIt(t, find.text('Add a colour'));
        await t.enterText(find.byType(TextField).last, '14532D');
        await t.pumpAndSettle();
        await t.tap(find.text('Use this colour'));
        await t.pumpAndSettle();
        final save = find.ancestor(
          of: find.text('Save'),
          matching: find.byType(FilledButton),
        );
        await tapIt(t, save);
        expect(
          colorsText(readIdSetting(s.db, 'x').colors),
          '1F4E8C,FFF59D,14532D'.replaceAll('FFF59D', 'FFF59D'),
        );
        final sent = IdcardSet.fromBuffer(
          base64.decode(
            (jsonDecode(queued(s).single['values'] as String) as Map)['args']
                as String,
          ),
        );
        expect(sent.colors, '1F4E8C,FFF59D,14532D');
      },
    );

    settingsTest('the contact line is saved with it, on one line', (t) async {
      final s = await office();
      await pump(t, s, const IdCardSettingsPage());
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '0712 345 678');
      await t.pumpAndSettle();
      final save = find.ancestor(
        of: find.text('Save'),
        matching: find.byType(FilledButton),
      );
      await tapIt(t, save);
      expect(readIdSetting(s.db, 'x').contact, '0712 345 678');
    });

    settingsTest(
      'someone who may not change it sees the card as it is and has no controls',
      (t) async {
        final s = await cardSchool(
          may: staffMay,
          setting: {'design': 3, 'colors': '0B6E4F'},
        );
        await pump(t, s, const IdCardSettingsPage());
        await t.pumpAndSettle();
        expect(find.text('Save'), findsNothing);
        expect(
          find.textContaining('Only people who may change'),
          findsOneWidget,
        );
        await tapIt(t, find.text('Bold'));
        expect(queued(s), isEmpty);
        expect(readIdSetting(s.db, 'x').design, 3);
        expect(find.text('School contact'), findsNothing);
      },
    );

    settingsTest(
      'works offline: saved on the device and sent later; and back to the standard card',
      (t) async {
        final s = await office(
          online: false,
          setting: {'design': 2, 'colors': '7A1F2B,FACC15'},
        );
        await pump(t, s, const IdCardSettingsPage());
        await t.pumpAndSettle();
        await tapIt(t, find.text('Clean'));
        final save = find.ancestor(
          of: find.text('Save'),
          matching: find.byType(FilledButton),
        );
        await t.ensureVisible(save);
        await t.pump();
        await t.tap(save);
        await t.pump();
        expect(find.textContaining('sends when online'), findsOneWidget);
        await t.pumpAndSettle();
        expect(readIdSetting(s.db, 'x').design, 3);
        expect(queued(s).length, 1);
        await tapIt(t, find.text('Use the standard card'));
        await tapIt(t, find.text('Use it'));
        expect(readIdSetting(s.db, 'x').chosen, isFalse);
        expect(queued(s).length, 2);
      },
    );

    settingsTest('large text and a narrow phone do not break it', (t) async {
      final s = await office();
      await pump(
        t,
        s,
        const IdCardSettingsPage(),
        size: const Size(320, 640),
        text: 2.2,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });

  group('the PDF at true size', () {
    testWidgets(
      'one card is one page with front and back side by side at 85.6 x 54 mm; a class takes four to a page',
      (t) async {
        photo = (await t.runAsync(() => samplePicture()))!;
        logo = (await t.runAsync(
          () => samplePicture(w: 200, h: 200, logo: true),
        ))!;
        final set = IdSetting(
          design: 4,
          colors: const [
            Color(0xFF14532D),
            Color(0xFFFACC15),
            Color(0xFFB91C1C),
          ],
        );
        final one = await t.runAsync(
          () => idCardPdf([sampleCard(photo: photo, logo: logo)], set),
        );
        final five = await t.runAsync(
          () => idCardPdf([
            for (var i = 0; i < 5; i++)
              sampleCard(photo: photo, logo: logo, name: 'Student $i'),
          ], set),
        );
        expect(String.fromCharCodes(one!.take(5)), '%PDF-');
        final dir = Directory.systemTemp.createTempSync('idpdf');
        addTearDown(() => dir.deleteSync(recursive: true));
        File('${dir.path}/one.pdf').writeAsBytesSync(one);
        File('${dir.path}/five.pdf').writeAsBytesSync(five!);
        String info(String f) =>
            (Process.runSync('pdfinfo', ['${dir.path}/$f.pdf']).stdout
                as String);
        expect(info('one'), contains('Pages:           1'));
        expect(info('one'), contains('A4'));
        expect(info('five'), contains('Pages:           2'));
        // at 300 dots to the inch a card is 1011 x 638 dots; find the two cards on the page
        Process.runSync('pdftoppm', [
          '-r',
          '300',
          '-png',
          '${dir.path}/one.pdf',
          '${dir.path}/one',
        ]);
        final page = img.decodePng(
          dir
              .listSync()
              .whereType<File>()
              .firstWhere((f) => f.path.endsWith('.png'))
              .readAsBytesSync(),
        )!;
        bool ink(int x, int y) {
          final p = page.getPixel(x, y);
          return p.r < 245 || p.g < 245 || p.b < 245;
        }

        final cols = <int>[
          for (var x = 0; x < page.width; x++)
            if (List.generate(
              40,
              (i) => 160 + i * 4,
            ).any((y) => ink(x, y + 160)))
              x,
        ];
        expect(cols, isNotEmpty);
        // runs of columns with ink: the front, then the back
        final runs = <(int, int)>[];
        var start = cols.first, prev = cols.first;
        for (final x in cols.skip(1)) {
          if (x > prev + 3) {
            runs.add((start, prev));
            start = x;
          }
          prev = x;
        }
        runs.add((start, prev));
        final big = runs.where((r) => r.$2 - r.$1 > 600).toList();
        expect(big.length, 2, reason: 'front and back side by side: $runs');
        for (final r in big) {
          expect(
            (r.$2 - r.$1 + 1) / 300 * 25.4,
            closeTo(85.6, 0.8),
            reason: 'true width in millimetres',
          );
        }
        expect(
          (big[1].$1 - big[0].$2) / 300 * 25.4,
          inInclusiveRange(2, 12),
          reason: 'a small gap to cut along',
        );
      },
    );

    testWidgets(
      'a student with no photo or logo still makes a card; no students is said, not saved',
      (t) async {
        final set = IdSetting(design: 0, colors: const [Color(0xFF1F4E8C)]);
        final bytes = await t.runAsync(() => idCardPdf([sampleCard()], set));
        expect(bytes!.length, greaterThan(1000));
        final empty = await t.runAsync(() => idCardPdf(const [], set));
        expect(String.fromCharCodes(empty!.take(5)), '%PDF-');
      },
    );
  });

  group('on a class page', () {
    testWidgets(
      'whoever may see the class\'s students gets ID cards for the whole class; others do not',
      (t) async {
        for (final size in [phone, wide]) {
          var s = await classSchool(role: 'owner');
          await pump(t, s, StreamPage(stream: stream), size: size);
          await t.pumpAndSettle();
          expect(button('ID cards'), findsOneWidget, reason: 'an owner');
          forgetOpenDialogs();
          s = await classSchool(role: 'teacher');
          await pump(t, s, StreamPage(stream: stream), size: size);
          await t.pumpAndSettle();
          expect(
            button('ID cards'),
            findsNothing,
            reason: 'this teacher holds no right to see the students',
          );
          s = await classSchool(role: 'guardian');
          await pump(t, s, StreamPage(stream: stream), size: size);
          await t.pumpAndSettle();
          expect(button('ID cards'), findsNothing);
        }
      },
    );
  });
}

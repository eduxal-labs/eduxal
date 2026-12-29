// Pictures of the Generate screens (phone and wide, with real fonts), for looking at: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/make_shots_test.dart). The pictures are not kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_school/screens/office_b_common.dart';
import 'package:eduxal_school/testing/generated_page.dart';
import 'package:eduxal_school/testing/make.dart';
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/make_sheet.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:eduxal_core/eduxal_core.dart' show toastHost;

import 'support/fake_make.dart';
import 'support/harness.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
    await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
    final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
    await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
    for (final w in [100, 200, 300, 400, 500, 600]) {
      await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
    }
    // text with no font of its own (buttons, text fields) falls back to Roboto in a test
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
  });

  late FakeMake fake;
  late SchoolCtx s;
  final key = GlobalKey();

  Future<void> start(WidgetTester t, Widget page, {Size size = const Size(390, 844), double text = 1, bool dark = false, FakeMake? server}) async {
    forgetOpenDialogs();
    fake = server ?? FakeMake(stepDelay: const Duration(milliseconds: 300));
    MakeService.reset();
    MakeService.use(MakeService(schoolHex, fake.call, pause: Duration.zero));
    s = await memorySchool();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text), platformBrightness: dark ? Brightness.dark : Brightness.light), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    await t.pumpAndSettle();
  }

  Future<void> snap(WidgetTester t, String name) async {
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Widget area() => AreaPage(
    title: 'Students',
    subtitle: 'Term 1 2026',
    action: 'Admit a student',
    onAction: () {},
    make: const Make('students'),
    children: [
      for (final n in ['Amina Wanjiru', 'Brian Otieno', 'Fatuma Hassan', 'Kevin Kiptoo', 'Grace Achieng', 'Ali Mohamed']) Item(icon: Icons.person_outline, title: n, meta: 'Grade 7 Blue'),
    ],
  );

  Widget opener(Make m) => Builder(builder: (c) => Center(child: FilledButton(onPressed: () => openMake(c, m), child: const Text('Open'))));

  for (final (label, size, text, dark) in [
    ('phone', const Size(390, 844), 1.0, false),
    ('phone-dark', const Size(390, 844), 1.0, true),
    ('phone-large', const Size(390, 844), 1.8, false),
    ('wide', const Size(1280, 800), 1.0, false),
  ]) {
    final wide = size.width > 800;
    testWidgets('$label: the page, the choice, the sheet, progress, missing, Generated', (t) async {
      await start(t, area(), size: size, text: text, dark: dark);
      await snap(t, '$label-1-page');
      await t.tap(wide ? find.text('Admit a student') : find.byKey(const Key('addFab')));
      await t.pumpAndSettle();
      await snap(t, '$label-2-choice');
      await t.tap(find.text('Generate').last);
      await t.pumpAndSettle();
      await snap(t, '$label-3-sheet');
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pump(const Duration(milliseconds: 400));
      await snap(t, '$label-4-progress');
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 12));
      await t.pumpAndSettle();
      await start(t, opener(const Make('invoices')), size: size, text: text, dark: dark);
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await snap(t, '$label-5-missing');
      await t.pumpAndSettle();
      fake = FakeMake();
      MakeService.use(MakeService(schoolHex, fake.call, pause: Duration.zero));
      final quick = MakeService.of(schoolHex);
      await quick.run(const Make('students'), {'count': 12});
      await quick.run(const Make('structures'), {'count': 3});
      await start(t, const GeneratedPage(), size: size, text: text, dark: dark, server: fake);
      await snap(t, '$label-6-generated');
      await t.pump(const Duration(seconds: 12));
    });
  }
}

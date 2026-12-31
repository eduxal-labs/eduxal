// Pictures (phone 390 and wide 1280, the real theme and fonts) of the pages of the exam types, only when SHOTS names a folder (SHOTS=/some/folder flutter test
// test/exams/types_shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/blend_page.dart';
import 'package:eduxal_school/exams/blend_setup.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/types_data.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import '../support/shell_kit.dart' show startShellTests;
import 'exam_school.dart';
import 'types_layout_test.dart' show pagesOfTypes;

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
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
  });

  final key = GlobalKey();
  Future<void> show(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {Future<void> Function()? then}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: schoolTheme(),
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await then?.call();
    expect(t.takeException(), isNull, reason: name);
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  const pageNames = {
    'type auto': 'type_choice',
    'consolidated setup': 'blend_setup',
    'year setup': 'year_setup',
    'consolidated page': 'blend_page',
    'consolidated kept page': 'blend_kept_page',
    'marks': 'blend_marks',
    'supplementary setup': 'supp_setup',
    'supplementary kept page': 'supp_page',
    'supplementary auto page': 'supp_auto_page',
    'supplementary steps': 'supp_steps',
    'exams list': 'exams_list',
    'report card': 'report_card',
    'import': 'import',
  };
  for (final (label, size) in [('390', const Size(390, 1900)), ('1280', const Size(1280, 1100))]) {
    testWidgets('pages of the exam types $label', (t) async {
      await startShellTests(t);
      final (x, pages) = await pagesOfTypes();
      for (final e in pageNames.entries) {
        await t.pumpWidget(const SizedBox.shrink());
        await show(t, x.s, pages[e.key]!(), size, '${e.value}_$label', then: () async {
          if (e.key == 'consolidated setup') {
            for (final n in ['Opener', 'Mid term', 'End term']) {
              await t.tap(find.text(n));
              await t.pump();
            }
          }
        });
      }
      await t.pumpWidget(const SizedBox.shrink());
      await show(t, x.s, BlendMarksPage(exam: hexOf(x.s.db.first('SELECT id FROM exams WHERE name = ?', ['Term 1 kept'])!['id']), stream: hx(X.blue)), size, 'blend_sheet_$label', then: () async {
        await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
        await t.pumpAndSettle();
      });
      void unused() => (BlendSetupPage, typeWritten, kindKept);
    });
  }
}

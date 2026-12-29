// Pictures of the days and bell times step (phone and wide, with real fonts), for looking at: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/bell_shots_test.dart). The pictures are not kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/timetable/setup_page.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bell_step_test.dart' as b;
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
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
  });

  final key = GlobalKey();

  Future<SchoolCtx> start(WidgetTester t, Size size, {double text = 1}) async {
    final s = await b.bellSchool(grades: 9, more: {4: ['East', 'West']});
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: const Scaffold(body: SetupPage()),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return s;
  }

  Future<void> snap(WidgetTester t, String name) async {
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> top(WidgetTester t) async {
    await t.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await t.pumpAndSettle();
  }

  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('pictures of the step ($label)', (t) async {
      await start(t, size);
      await snap(t, '$label-1-empty');
      await b.makeDay(t);
      await top(t);
      await snap(t, '$label-2-first-grade');
      await t.tap(find.text('Fri'));
      await t.pumpAndSettle();
      await snap(t, '$label-3-friday');
      await t.tap(find.text('Mon'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('bell-starts')));
      await t.pumpAndSettle();
      await snap(t, '$label-4-wheels');
      await b.go(t);
      await top(t);
      await snap(t, '$label-5-second-grade-copy');
      await b.tapOn(t, find.byKey(const ValueKey('bell-add-lesson')));
      await snap(t, '$label-6-ask-length');
      await t.tap(find.byKey(const ValueKey('length-done')));
      await t.pumpAndSettle();
      await top(t);
      await snap(t, '$label-7-changed');
      for (var i = 0; i < 2; i++) {
        await b.go(t);
      }
      await top(t);
      await snap(t, '$label-8-grade-4-classes');
      await b.tapOn(t, find.text('4 West'));
      await top(t);
      await snap(t, '$label-9-class-chosen');
      await b.tapOn(t, b.inSlots('Lesson 2'));
      await snap(t, '$label-10-slot');
    });
  }

  testWidgets('pictures: small phone with large text', (t) async {
    await start(t, const Size(320, 640), text: 2);
    await b.makeDay(t);
    await top(t);
    await snap(t, 'small-1');
  });
}

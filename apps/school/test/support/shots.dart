// Pictures of a page in the app's own look (real theme and fonts), for looking at while building: only made when SHOTS names a folder.
// They are never kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'shell_kit.dart' show loadRealFonts;

String? get shotsDir => Platform.environment['SHOTS'];

final _key = GlobalKey();

Future<void> loadFonts(WidgetTester t) => t.runAsync(loadRealFonts);

/// Shows [page] in the school at [size] and text scale, waits for it, and (when SHOTS is set) writes a picture.
Future<void> shoot(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {double text = 1, bool dark = false, Future<void> Function()? then, bool write = true, int waits = 40}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: School(
      ctx: s,
      child: MaterialApp(
        theme: dark ? ThemeData.dark() : schoolTheme(),
        debugShowCheckedModeBanner: false,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
        home: Scaffold(backgroundColor: dark ? const Color(0xFF12152B) : null, body: page),
      ),
    ),
  ));
  for (var i = 0; i < waits; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pump(const Duration(milliseconds: 1500));
  if (then != null) {
    await then();
    await t.pump(const Duration(milliseconds: 800));
  }
  final dir = shotsDir;
  if (dir == null || !write) return;
  await t.runAsync(() async {
    final r = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await r.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

// Pictures (phone 390 and wide 1280, the app's own theme and fonts) of the academics pages, for looking at: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/academics/shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/settings/academic/calendar_page.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:eduxal_school/settings/academic/new_year_page.dart';
import 'package:eduxal_school/settings/academic/promotion_page.dart';
import 'package:eduxal_school/settings/academic/promotion_run_page.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import '../support/harness.dart';
import '../support/shell_kit.dart' show loadRealFonts;
import 'kit.dart';
import 'promotion_run_test.dart' show runSchool;

String g(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  final key = GlobalKey();
  Future<void> shot(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {Future<void> Function()? then, double text = 1}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          theme: schoolTheme(),
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    await then?.call();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull, reason: name);
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  }

  setUpAll(() {});
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    testWidgets('pictures of the academics pages ($label)', (t) async {
      await t.runAsync(loadRealFonts);
      final s = await runSchool(year: 150, number: 2019);
      yearsSchool(s);
      insertRow(s.db, 'promotion', {'id': aid(1), 'enabled': 1, 'since': 1, 'each': 0, 'timing': 0, 'after': 14, 'month': 1, 'day': 5, 'basis': 0, 'rule': 0, 'pass': 5000, 'enough': 50, 'auto': 0, 'updated': 1});
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'subject': aid(210), 'label': 'Pass', 'min': 5000, 'max': 10000, 'points': 1, 'position': 0, 'created': 1});
      insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'subject': aid(210), 'label': 'Fail', 'min': 0, 'max': 4999, 'points': 0, 'position': 1, 'created': 1});
      s.db.touch({'promotion', 'school_bands'});
      s.sync.onlineNow.value = true;
      await shot(t, s, const AcademicsScreen(), size, 'years-$label');
      await shot(t, s, const NewYearPage(), size, 'new-year-$label');
      await shot(t, s, const CalendarPage(), size, 'calendar-$label');
      await shot(t, s, const PromotionPage(), size, 'promotion-$label');
      await shot(t, s, PromotionRunPage(run: g(400)), size, 'run-$label');
      await shot(t, s, const GradingPage(), size, 'grading-$label');
      await shot(t, s, GradeGradingPage(grade: g(201)), size, 'grade-$label');
      await shot(t, s, ScalePage(grade: g(202), subject: g(212)), size, 'scale-$label');
      await shot(t, s, ScalePage(grade: g(201), subject: g(210)), size, 'scale-own-$label');
    });
  }
}

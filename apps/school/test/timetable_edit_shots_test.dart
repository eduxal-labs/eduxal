// Pictures of the timetable while Edit is on, with something changed, and of the question on leaving (wide, real fonts), for looking at: only when SHOTS
// names a folder (SHOTS=/some/folder flutter test test/timetable_edit_shots_test.dart). The pictures are not kept in the repository.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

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
  testWidgets('pictures of Edit with unsaved changes', (t) async {
    await startShellTests(t);
    final s0 = await timetableSchool(published: false, owner: false);
    final s = holding(s0, [('slots', 'view', null), ('slots', 'drafts', null), ('timetables', 'drafts', null), ('slots', 'move', null)]);
    session.user.put('tt:view${s.id}', 'full');
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: schoolTheme(),
          builder: (c, w) => toastHost(c, w),
          home: Scaffold(body: TimetablePage(id: hexOf(Ids.tt))),
        ),
      ),
    ));
    await t.pumpAndSettle();
    Future<void> snap(String name) async {
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(() async {
        final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await r.toImage(pixelRatio: 1);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    await snap('edit-1-on');
    final g = await t.startGesture(t.getCenter(find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn).first));
    await g.moveBy(const Offset(30, 0));
    await g.moveBy(const Offset(30, 0));
    await g.up();
    await t.pumpAndSettle();
    await snap('edit-2-changed');
    unawaited(Navigator.of(t.element(find.byType(TimetablePage))).maybePop());
    await t.pumpAndSettle();
    await snap('edit-3-leaving');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}

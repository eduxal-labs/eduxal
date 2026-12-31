// Pictures (phone 390 and wide 1280, the app's own theme and real fonts) of the Departments pages, empty and full: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/departments_shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/department_work.dart';
import 'package:eduxal_school/screens/office_departments.dart';
import 'package:eduxal_school/screens/minutes_page.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/dept_data.dart';
import 'support/shell_kit.dart';

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  final key = GlobalKey();

  Future<void> show(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {String? tap, String? type, double text = 1, Future<void> Function(WidgetTester)? then}) async {
    if (size.width == 320) text = 2;
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          theme: schoolTheme(),
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: KeyedSubtree(key: ValueKey(name), child: page),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    if (tap != null) {
      await t.tap(find.text(tap).first);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
    }
    if (then != null) {
      await then(t);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }
    expect(t.takeException(), isNull, reason: name);
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
    // what was opened over the page goes before the next picture
    t.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
    await t.pump(const Duration(milliseconds: 600));
  }

  for (final (label, size) in [('390', const Size(390, 844)), ('1280', const Size(1280, 800)), ('320big', const Size(320, 640))]) {
    for (final full in [false, true]) {
      final f = full ? 'full' : 'empty';
      shellTest('department $f at $label', (t) async {
        final sync = schoolOf(whos.first, full: true);
        if (full) fillDepartment(sync.db);
        final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(sync.db, whos.first), currency: 'KES', openSection: (_) {});
        await show(t, s, Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: DepartmentsTab(rows: departmentsOf(sync.db)))), size, 'dept_list_${f}_$label');
        await show(t, s, DepartmentPage(id: hexOf(D.dept)), size, 'dept_members_${f}_$label');
        await show(t, s, DepartmentPage(id: hexOf(D.dept), tab: 'meetings'), size, 'dept_meetings_${f}_$label');
        await show(t, s, DepartmentPage(id: hexOf(D.dept), tab: 'requests'), size, 'dept_requests_${f}_$label');
        if (full) {
          await show(t, s, MeetingPage(id: hexOf(D.held)), size, 'meeting_held_$label');
          await show(t, s, MeetingPage(id: hexOf(D.coming)), size, 'meeting_coming_$label');
          await show(t, s, MeetingPage(id: hexOf(D.oldText)), size, 'meeting_text_$label');
          await show(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size, 'minutes_write_$label');
        }
        await show(t, s, MinutesPage(meeting: hexOf(D.coming)), size, 'minutes_new_$label');
        if (full) {
          await show(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size, 'minutes_task_$label', then: (t) async {
            await t.tap(find.byKey(ValueKey('who-${hexOf(D.deputy)}')));
            await t.pump();
            await t.tap(find.text('Task').first);
            await t.pump();
            await t.enterText(find.byType(TextField).last, 'Count the goggles in the store room');
            await t.pump();
          });
          await show(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size, 'minutes_tap_$label', then: (t) async {
            await t.tap(find.text('A draft entry of the next version.'));
            await t.pump(const Duration(milliseconds: 600));
          });
          await show(t, s, DepartmentPage(id: hexOf(D.dept)), size, 'add_people_$label', then: (t) async {
            await t.tap(find.byTooltip('Add someone').first);
            await t.pump(const Duration(milliseconds: 600));
            await t.pump(const Duration(milliseconds: 600));
          });
          await show(t, s, DepartmentPage(id: hexOf(D.dept), tab: 'meetings'), size, 'plan_$label', then: (t) async {
            await t.tap(find.byTooltip('Plan a meeting').first);
            await t.pump(const Duration(milliseconds: 600));
            await t.pump(const Duration(milliseconds: 600));
          });
        }
      });
    }
  }
}

// Pictures of the dispute pages, at phone and wide size, light and dark, at twice the pixels. They are written only when SHOTS is set to a folder
// (they are not kept in the repository); without it this only checks that every page draws without a layout error.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/dispute_data.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/screens/disputes.dart';
import 'package:eduxal_school/screens/office_b_common.dart' show AreaPage;
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/screens/salaries_runs.dart' show RunPage;

import 'support/dispute_fixture.dart';
import 'support/pay_fixture.dart';

Future<void> shot(WidgetTester t, String name, GlobalKey key) async {
  if (outDir == null) return;
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(outDir!).createSync(recursive: true);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(fonts);

  for (final (label, size) in [('phone', const Size(390, 1700)), ('wide', const Size(1280, 1300))]) {
    // The app has no dark theme (one light ThemeData, fixed colours), so there is nothing dark to draw: pictures are light only.
    for (final (mode, brightness) in [('light', Brightness.light)]) {
      testWidgets('dispute pages, $label $mode', (t) async {
        Future<void> page(String name, SchoolCtx s, Widget w, {Future<void> Function()? then}) async {
          final key = GlobalKey();
          await show(t, s, w, size: size, light: brightness, key: key);
          if (then != null) await then();
          expect(t.takeException(), isNull, reason: '$name $label $mode');
          await shot(t, '$name-$label-$mode', key);
        }

        final brianCtx = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
        final brian = brianCtx;
        await page('1-pay-receipts', brian, const StaffPayPage());
        final r = receiptsOf(brianCtx.db, id(3)).firstWhere((x) => hexOf(x['id']) == hexId(200));
        await page('2-dispute-form', brian, DisputeFormPage(receipt: r), then: () async {
          await t.tap(find.byKey(const Key('claim-1')));
          await t.pumpAndSettle();
          await t.enterText(field('got-amount'), '30000');
          await t.enterText(field('dispute-note'), 'Only part of it came');
          await t.pumpAndSettle();
        });
        await page('3-timeline-safaricom-person', brian, DisputePage(id: hexId(212)));
        final fin = await disputeSchool(can: merge(bursar, {...finance, 'disbursements': ['list', 'prepare']}), asUser: me);
        await page('3-timeline-safaricom-finance', fin, DisputePage(id: hexId(212)));
        await page('3-payer-cannot-answer', fin, DisputePage(id: hexId(211)));
        await page('4-agreed-next-finance', fin, DisputePage(id: hexId(214)));
        final caro = await disputeSchool(can: merge(person, mine), asUser: hexId(4));
        await page('4-agreed-next-person', caro, DisputePage(id: hexId(214)));
        final owner = await disputeSchool(can: merge(bursar, finance), asUser: me, owner: true);
        await page('5-finance-list-banner', owner, const AreaPage(title: 'Disputes', subtitle: 'Finance', children: [DisputesTab()]));
        await page('6-run-warning', fin, RunPage(id: hexId(31)));
        await page('7-decided-person', await disputeSchool(can: merge(person, mine), asUser: hexId(2)), DisputePage(id: hexId(215)));
        await page('8-answer-form', fin, DisputePage(id: hexId(213)), then: () async {
          await t.tap(find.text('Answer').last);
          await t.pumpAndSettle();
        });
      });
    }
  }
}

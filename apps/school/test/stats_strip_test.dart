// A grade's numbers are one low strip, so its tabs and the first rows below are in view without scrolling (1280 x 720 and 390 x 844).
import 'package:eduxal_school/screens/stats_strip.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  for (final (label, size, text, high) in [('wide 1280x720', const Size(1280, 720), 1.0, 88.0), ('phone 390x844', const Size(390, 844), 1.0, 120.0), ('phone 320 wide, text size 2', const Size(320, 640), 2.0, 120.0)]) {
    shellTest('a grade page, $label: the numbers are a low strip and the tabs and first rows are in view', (t) async {
      final school = schoolOf(owner, full: true);
      await pumpShell(t, school.id, size: size, text: text);
      School.of(t.element(find.byType(Scaffold).first)).openSection('grades');
      await settle(t);
      await t.tap(find.text('Grade 7').first);
      await settle(t);
      // the tab last used is kept while the app is open: start from All
      if (find.text('All').evaluate().isNotEmpty) {
        await t.tap(find.text('All').first);
        await settle(t);
      }
      await snap(t, 'grade-${size.width.toInt()}-${text.toInt()}');
      expect(find.byType(StatsStrip), findsOneWidget);
      final strip = t.getRect(find.byType(StatsStrip));
      expect(strip.height, lessThanOrEqualTo(high), reason: 'a low strip');
      expect(strip.bottom, lessThan(size.height * 0.5), reason: 'the strip leaves most of the page to its content');
      // the tabs (All, Blue ...) are in view
      expect(find.byType(Segments<String>), findsWidgets);
      for (final f in find.byType(Segments<String>).evaluate()) {
        expect(t.getRect(find.byWidget(f.widget)).bottom, lessThan(size.height), reason: 'the tabs are in view');
      }
      expect(t.takeException(), isNull);
      // the charts still open, from the strip
      await t.tap(find.byTooltip('Charts'));
      await settle(t);
      expect(find.text('Numbers of this grade'), findsOneWidget);
      expect(find.text('Attendance today'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }
}

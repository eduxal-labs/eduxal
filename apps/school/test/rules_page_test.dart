// The rules page of a teacher: one page, a tab for each day; Free, Never or Only; the whole day or some times; Must or Try; and a copy to the
// other days. What was set is what is saved (one rule for each kind, with the times of a day of its own when they differ), and it reads back.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/timetable/limits.dart';
import 'package:eduxal_school/timetable/rules_page.dart';
import 'package:flutter/material.dart' show Scrollable;
import 'package:flutter/painting.dart' show Offset, Size;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

Future<void> tapSeen(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('a day rule reads back from the saved rules, and the first rule of a day keeps it', () {
    final l = [
      Limit(id: 'a', teacher: 't', mode: 0, days: 1, periods: null, strong: true, created: 1),
      Limit(id: 'b', teacher: 't', mode: 1, days: 2, periods: 5, strong: false, created: 2),
      Limit(id: 'c', teacher: 't', mode: 0, days: 5, periods: null, strong: true, created: 3),
    ];
    final r = dayRulesOf(l, teacher: 't');
    expect(r.days[1]!.mode, 0);
    expect(r.days[1]!.whole, isTrue);
    expect(r.days[2]!.mode, 1);
    expect(r.days[2]!.strong, isFalse);
    expect(r.days[2]!.positions, {1, 3});
    expect(r.others.map((x) => x.id), ['c'], reason: 'Monday is also in the third rule: it stays as it is, the first rule keeps the day');
    expect(r.managed.map((x) => x.id), ['a', 'b']);
  });

  for (final (label, size, text) in [
    ('phone', const Size(390, 844), 1.0),
    ('small, large text', const Size(320, 640), 2.0),
    ('wide', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('Never on Monday, only some times on Tuesday (try), copied to Wednesday and saved ($label)', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      await pumpPage(
        t,
        s,
        RulesPage(teacher: hexOf(Ids.tom)),
        size: size,
        text: text,
      );
      expect(t.takeException(), isNull);
      for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
        expect(find.text(d), findsOneWidget, reason: 'a tab for $d');
      }
      await tapSeen(t, find.text('Never'));
      expect(find.text('Mon •'), findsOneWidget, reason: 'a day with a rule is marked');
      await tapSeen(t, find.text('Tue'));
      await tapSeen(t, find.text('Only'));
      await tapSeen(t, find.text('Whole day'));
      await tapSeen(t, find.text('08:00').first);
      await tapSeen(t, find.text('Try'));
      await tapSeen(t, find.text('Copy to other days'));
      await t.pumpAndSettle();
      expect(find.text('Copy Tuesday to'), findsWidgets);
      for (final d in ['Monday', 'Thursday', 'Friday']) {
        await tapSeen(t, find.text(d).last);
      }
      await tapSeen(t, find.text('Copy').last);
      await t.pump(const Duration(seconds: 6)); // the toast that says it was copied goes away
      await t.pumpAndSettle();
      await t.dragUntilVisible(find.text('Wed •'), find.byType(Scrollable).first, const Offset(0, 200));
      expect(find.text('Wed •'), findsOneWidget);
      await tapSeen(t, find.text('Save'));
      expect(t.takeException(), isNull);
      final saved = limitsOf(s).all().where((l) => l.teacher == hexOf(Ids.tom)).toList();
      expect(saved.length, 2, reason: 'one Never rule, one Only rule for Tuesday and Wednesday');
      final never = saved.firstWhere((l) => l.mode == 0), only = saved.firstWhere((l) => l.mode == 1);
      expect(never.weekdays, [1]);
      expect(never.strong, isTrue);
      expect(never.periods, isNull, reason: 'the whole day');
      expect(only.weekdays, [2, 3]);
      expect(only.strong, isFalse, reason: 'Try');
      expect(only.periods, isNotNull, reason: 'the times that were tapped');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }
}

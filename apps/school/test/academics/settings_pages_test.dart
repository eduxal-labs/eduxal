// The academic settings: the school calendar (terms in a year, the day it starts, each term and its holiday, with the year they give shown as you change them), promotion
// (off at first; when it happens and what decides; a grade's own way) and who sees which row of Settings.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/settings/academic/calendar_page.dart';
import 'package:eduxal_school/settings/academic/promotion_data.dart';
import 'package:eduxal_school/settings/academic/promotion_page.dart';
import 'package:eduxal_school/settings/academic_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton;

import '../support/grants.dart';
import '../support/harness.dart';
import 'kit.dart';

/// The text box that holds this text.
Finder typed(String text) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text);

bool enabled(WidgetTester t, String label) => t.widget<FilledButton>(find.widgetWithText(FilledButton, label)).onPressed != null;

void main() {
  group('the school calendar', () {
    testWidgets('three terms from January are what a school has before it chooses, with the year they give', (t) async {
      final s = await memorySchool(test: false);
      await pumpPage(t, s, const CalendarPage(), size: const Size(390, 2600));
      expect(find.text('Trimester'), findsOneWidget);
      expect(find.text('THE YEAR THIS GIVES'), findsOneWidget);
      for (final n in ['Term I', 'Term II', 'Term III']) {
        expect(find.text(n), findsWidgets);
      }
      expect(find.text('13 weeks'), findsWidgets);
      expect(find.textContaining('of holiday'), findsWidgets);
      expect(enabled(t, 'Save'), isFalse, reason: 'nothing changed');
    });

    testWidgets('a semester has two terms, another number of terms is chosen from one to six', (t) async {
      final s = await memorySchool(test: false);
      await pumpPage(t, s, const CalendarPage(), size: const Size(390, 2600));
      await t.tap(find.text('Semester'));
      await t.pumpAndSettle();
      expect(find.text('Term III'), findsNothing);
      expect(find.text('Term II'), findsWidgets);
      await t.tap(find.text('Another number'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel('5 terms'));
      await t.pumpAndSettle();
      expect(find.text('Term V'), findsWidgets);
      expect(find.text('Term VI'), findsNothing);
      await t.tap(find.bySemanticsLabel('6 terms'));
      await t.pumpAndSettle();
      expect(find.text('Term VI'), findsWidgets);
      expect(find.textContaining('longer than a year'), findsNothing, reason: 'the ready plan for six fits a year');
    });

    testWidgets('changing a length changes the year shown, a term with no length says so and cannot be saved, and saving sends the whole calendar', (t) async {
      final s = await memorySchool(test: false);
      await pumpPage(t, s, const CalendarPage(), size: const Size(390, 2600));
      final boxes = find.byType(EditableText);
      await t.enterText(boxes.at(0), '12');
      await t.pump();
      expect(find.text('12 weeks'), findsWidgets);
      await t.enterText(boxes.at(0), '');
      await t.pump();
      expect(find.textContaining('Term I can last 1 to 52 weeks'), findsOneWidget);
      expect(enabled(t, 'Save'), isFalse);
      await t.enterText(boxes.at(0), '12');
      await t.enterText(boxes.at(1), '27');
      await t.pump();
      // the holiday after term I is counted in days: 27
      await t.tap(find.text('Days').at(1));
      await t.pumpAndSettle();
      expect(find.textContaining('27 days of holiday'), findsOneWidget);
      expect(enabled(t, 'Save'), isTrue);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final q = queuedAll(s.db);
      expect(q.map((x) => x.name), ['settings.calendar']);
      final m = q.single.msg(SettingsCalendar.fromBuffer);
      expect(m.terms.toInt(), 3);
      expect(m.plan.length, 3);
      expect([for (final p in m.plan) p.number.toInt()], [1, 2, 3]);
      expect(m.plan[0].length.toInt(), 12);
      expect(m.plan[0].unit.toInt(), 1);
      expect(m.plan[0].gap.toInt(), 27);
      expect(m.plan[0].gapunit.toInt(), 0);
      expect(s.db.count('SELECT count(*) FROM term_plans'), 3);
      expect(s.db.value('SELECT terms FROM calendar'), 3);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('the saved calendar is what the page shows next time', (t) async {
      final s = await memorySchool(test: false);
      insertRow(s.db, 'calendar', {'id': bytesOf(s.id), 'terms': 2, 'month': 2, 'day': 9, 'updated': 1});
      insertRow(s.db, 'term_plans', {'number': 1, 'length': 4, 'unit': 2, 'gap': 1, 'gapunit': 2});
      insertRow(s.db, 'term_plans', {'number': 2, 'length': 5, 'unit': 2, 'gap': 3, 'gapunit': 2});
      await pumpPage(t, s, const CalendarPage(), size: const Size(390, 2600));
      expect(find.text('Semester'), findsOneWidget);
      expect(find.text('Term III'), findsNothing);
      expect(typed('4'), findsOneWidget);
      expect(typed('5'), findsOneWidget);
      expect(find.text('Months'), findsWidgets);
      expect(find.text('9'), findsWidgets);
      expect(find.text('February'), findsWidgets);
    });
  });

  group('promotion', () {
    testWidgets('it is off at first; switched on it offers each year, 14 days after, the average of the year, a pass mark of 50 and a person who confirms', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, const PromotionPage(), size: const Size(390, 2600));
      expect(find.textContaining('Off. Students stay in their class'), findsOneWidget);
      expect(find.text('HOW OFTEN'), findsNothing);
      await t.tap(find.text('Promote students'));
      await t.pumpAndSettle();
      expect(find.text('HOW OFTEN'), findsOneWidget);
      expect(find.text('A person confirms'), findsOneWidget);
      expect(find.textContaining('Students are looked at 14 days after the year ends'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsPromotion.fromBuffer);
      expect(m.enabled, isTrue);
      expect([m.each.toInt(), m.timing.toInt(), m.after.toInt(), m.basis.toInt(), m.rule.toInt(), m.pass.toInt(), m.enough.toInt()], [0, 0, 14, 0, 0, 5000, 50]);
      expect(m.auto, isFalse);
      expect(promotionWords(readPromotion(s.db)), 'Each year, 14 days after it ends · you confirm');
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('each term, on a date, by itself: what is chosen is sent, and a pass grade needs a grade chosen', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, const PromotionPage(), size: const Size(390, 2600));
      await t.tap(find.text('Promote students'));
      await t.pumpAndSettle();
      for (final label in ['Each term', 'On a date', 'By itself', 'Pass grade']) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      expect(find.text('Choose the lowest grade that passes.'), findsOneWidget);
      expect(enabled(t, 'Save'), isFalse);
      await t.tap(find.text('The lowest grade that passes'));
      await t.pumpAndSettle();
      await t.tap(find.text('C · 2 points'));
      await t.pumpAndSettle();
      expect(enabled(t, 'Save'), isTrue);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsPromotion.fromBuffer);
      expect([m.each.toInt(), m.timing.toInt(), m.rule.toInt(), m.points.toInt()], [1, 1, 1, 2]);
      expect(m.auto, isTrue);
      expect(s.db.value('SELECT "each" FROM promotion'), 1);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('a grade may have its own pass mark, and a grade may be left alone', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, const PromotionPage(), size: const Size(390, 2600));
      await t.tap(find.text('Promote students'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Form 2'));
      await t.tap(find.text('Form 2'));
      await t.pumpAndSettle();
      await t.tap(find.text('Pass mark').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(EditableText).last, '40');
      await t.pump();
      await t.tap(find.text('Save').last);
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsPromotionGrade.fromBuffer);
      expect([m.rule.toInt(), m.pass.toInt(), m.skip], [0, 4000, false]);
      expect(s.db.value('SELECT pass FROM promotion_rules'), 4000);
      await t.pump(const Duration(seconds: 5));
    });
  });

  group('who sees which row of Settings', () {
    Future<void> rows(WidgetTester t, s) => pumpPage(t, s, Builder(builder: (c) => Column(children: academicSettings(c))));
    testWidgets('an owner sees the calendar, promotion and grading', (t) async {
      final s = await memorySchool(test: false);
      await rows(t, s);
      expect(find.text('School calendar'), findsOneWidget);
      expect(find.text('Promotion'), findsOneWidget);
      expect(find.text('Grading'), findsOneWidget);
      expect(find.textContaining('Three terms from January'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
    });
    testWidgets('someone who may change only the calendar sees only the calendar; someone who may change none sees none', (t) async {
      final s = await memorySchool(test: false, owner: false);
      await rows(t, holding(s, [('settings', 'calendar', null)]));
      expect(find.text('School calendar'), findsOneWidget);
      expect(find.text('Promotion'), findsNothing);
      expect(find.text('Grading'), findsNothing);
      await rows(t, holding(s, [('settings', 'view', null)]));
      expect(find.text('School calendar'), findsNothing);
      expect(find.text('Promotion'), findsNothing);
      expect(find.text('Grading'), findsNothing);
    });
    testWidgets('a promotion waiting to be confirmed is said on its row', (t) async {
      final s = await memorySchool(test: false);
      insertRow(s.db, 'promotions', {'id': aid(1), 'key': 'y:x', 'kind': 0, 'period': aid(2), 'state': 0, 'due': 1, 'made': 1, 'auto': 0, 'updated': 1});
      await rows(t, s);
      expect(find.text('To confirm'), findsOneWidget);
    });
  });
}

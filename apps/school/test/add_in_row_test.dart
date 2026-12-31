// In Finance the button that makes something (an expense, an account, a request, a budget, a sponsor ...) is an icon button with a tooltip in the
// SAME ROW as the tabs, at the far right (as in the other sections); on a phone it is the floating +. Words stay only where money moves.
import 'package:eduxal_core/eduxal_core.dart' show ExFab;
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

void main() {
  const tabs = [
    ('expenditure', 'Add expense'),
    ('budgets', 'New budget'),
    ('procurement', 'New request'),
    ('scholarships', 'Make awards'),
    ('fees', 'New fee structure'),
    ('bank', 'Add an account'),
  ];
  for (final (tab, tip) in tabs) {
    testWidgets('wide: $tab has "$tip" as an icon button in the tabs row, at the far right, with no worded button under the tabs', (t) async {
      final s = await memorySchool(test: false);
      await pumpPage(t, s, FinanceScreen(tab: tab), size: const Size(1280, 800));
      final add = find.byTooltip(tip);
      expect(add, findsOneWidget);
      expect(find.widgetWithText(FilledButton, tip), findsNothing);
      expect(find.widgetWithText(OutlinedButton, tip), findsNothing);
      // the row that holds it holds the tabs too, and it is at the right of them
      final row = find.ancestor(of: add, matching: find.byType(Row)).evaluate().map((e) => e.widget).whereType<Row>().firstWhere((r) => true);
      final withTabs = find.descendant(of: find.byWidget(row), matching: find.byType(Segments<String>));
      expect(withTabs, findsWidgets, reason: 'same row as the tabs');
      final tabsBox = t.getRect(withTabs.first);
      final addBox = t.getRect(add);
      expect(addBox.left, greaterThanOrEqualTo(tabsBox.right - 1), reason: 'at the right of the tabs');
      expect((addBox.center.dy - tabsBox.center.dy).abs(), lessThan(4), reason: 'one row');
      expect(t.takeException(), isNull);
    });

    testWidgets('phone: $tab has the floating + ("$tip") and nothing worded', (t) async {
      final s = await memorySchool(test: false);
      await pumpPage(t, s, FinanceScreen(tab: tab));
      expect(find.byType(ExFab), findsOneWidget);
      expect(find.byTooltip(tip), findsOneWidget);
      expect(find.widgetWithText(FilledButton, tip), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('money that moves keeps its words: Record a payment is a button with words, in the tabs row on a wide screen', (t) async {
    final s = await memorySchool(test: false);
    await pumpPage(t, s, const FinanceScreen(tab: 'payments'), size: const Size(1280, 800));
    expect(find.widgetWithText(FilledButton, 'Record a payment'), findsOneWidget);
    final b = t.getRect(find.widgetWithText(FilledButton, 'Record a payment'));
    final tabsBox = t.getRect(find.byType(Segments<String>).last);
    expect((b.center.dy - tabsBox.center.dy).abs(), lessThan(4), reason: 'one row with the tabs');
  });
}

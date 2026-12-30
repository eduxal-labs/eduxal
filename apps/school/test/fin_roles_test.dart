// Who sees which place of Finance, and how a payment taken offline shows as waiting until the school gives it its number, and goes when it is refused.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:fixnum/fixnum.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/fin_kit.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/grants.dart';
import 'support/harness.dart';

const _day = 86400000;

void main() {
  group('who sees which place', () {
    late dynamic base;
    setUp(() async => base = await memorySchool(test: false));

    test('the owner sees all fourteen, in order, and Pay for their own', () async {
      final tabs = financeTabs(base.access as dynamic);
      expect(tabs.take(14).toList(), ['dashboard', 'fees', 'payments', 'receipts', 'expenditure', 'budgets', 'accounting', 'bank', 'payroll', 'scholarships', 'procurement', 'reports', 'periods', 'settings']);
    });

    test('a clerk who takes payments and posts small expenses sees those places and not the books', () async {
      final s = holding(base, [('payments', 'list', null), ('payments', 'take', null), ('payments', 'receipt', null), ('expenses', 'list', null), ('expenses', 'post', null), ('invoices', 'list', null), ('students', 'list', null), ('tallies', 'view', null)]);
      final tabs = financeTabs(s.access);
      expect(tabs, containsAll(['payments', 'receipts', 'expenditure']));
      for (final no in ['accounting', 'bank', 'reports', 'periods', 'payroll', 'budgets', 'settings']) {
        expect(tabs, isNot(contains(no)), reason: no);
      }
    });

    test('a member of staff sees their own pay and requests, and nothing of the school\'s money', () async {
      final s = holding(base, [('payslips', 'mine', null), ('advances', 'request', null), ('purchases', 'create', null)]);
      expect(financeTabs(s.access), ['requests'], reason: 'their own requests (Pay joins them for a member of staff)');
    });

    test('a head of department sees their budget and nothing else', () async {
      final s = holding(base, [('budgets', 'list', null), ('budget_lines', 'list', null)]);
      expect(financeTabs(s.access), ['budgets']);
    });

    test('a teacher with no money lines has no Finance at all', () async {
      final s = holding(base, [('notices', 'list', null), ('timetables', 'list', null)]);
      expect(financeTabs(s.access), isEmpty);
      expect(hasFinanceMenu(s.access), isFalse);
    });

    test('the old names still open the new places', () {
      expect(financeAliases['overview'], 'dashboard');
      expect(financeAliases['expenses'], 'expenditure');
      expect(financeAliases['salaries'], 'payroll');
    });
  });

  group('offline, then online', () {
    testWidgets('a payment taken offline waits for its number; the number arrives; a refusal takes it away', (t) async {
      final s = await memorySchool(test: false, online: false);
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'terms', {'id': idOf(30), 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * _day, 'ends': now + 60 * _day});
      insertRow(s.db, 'students', {'id': idOf(40), 'name': 'Amina Wanjiru', 'number': 1, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
      Books.fake = (school, what, q) async => <String, Object?>{};
      addTearDown(() => Books.fake = null);
      final id = idOf(50);
      // taken on a phone with no signal: it is in the list at once, with the word "waiting" where the number will be
      s.sync.act(
        'payments',
        'take',
        PaymentsTake(id: id, student: idOf(40), amount: Int64(250000), paid: Int64(now), method: Int64(0)),
        what: 'Took a payment',
        local: (l) => l.put('payments', {'id': id, 'student': idOf(40), 'amount': 250000, 'method': 0, 'paid': now, 'status': 1, 'created': now, 'staff': idOf(1)}),
      );
      await pumpPage(t, s, const FinanceScreen(tab: 'receipts'));
      expect(find.textContaining('Amina Wanjiru'), findsWidgets);
      expect(find.textContaining('waiting'), findsWidgets, reason: 'no number until the school answers');
      expect(find.textContaining('#7'), findsNothing);
      // the school answers, with the number
      s.db.execute('UPDATE payments SET receipt = 7 WHERE id = ?', [id]);
      await t.pumpWidget(const SizedBox());
      await pumpPage(t, s, const FinanceScreen(tab: 'receipts'));
      expect(find.textContaining('7'), findsWidgets);
      expect(find.textContaining('waiting'), findsNothing);
      // a refusal: the row goes (the sync does that), and the list is empty again
      s.db.execute('DELETE FROM payments WHERE id = ?', [id]);
      await t.pumpWidget(const SizedBox());
      await pumpPage(t, s, const FinanceScreen(tab: 'receipts'));
      expect(find.textContaining('Amina Wanjiru'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });
}

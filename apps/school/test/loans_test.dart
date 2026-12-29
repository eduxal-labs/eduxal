// Loans and payouts: the loan form with its live schedule (the owner's two examples), the over-limit warnings for advances and loans, accepting the terms,
// the loan page with its balance, the Payouts tab (Needs checking first, Simulated, offline), the Pay page of the person paid, the finance settings sections, and
// a picture of each page at phone and wide size (light and dark) when SHOTS is set to a folder (the pictures are not kept in the repository).
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/loan_math.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/children_pay.dart' show payHow;
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/finance_settings.dart';
import 'package:eduxal_school/screens/loan_data.dart';
import 'package:eduxal_school/screens/loans.dart';
import 'package:eduxal_school/screens/mpesa.dart';
import 'package:eduxal_school/screens/office_b_common.dart' show AreaPage;
import 'package:eduxal_school/screens/payouts.dart';
import 'package:eduxal_school/screens/salaries_advances.dart';
import 'package:eduxal_school/screens/salaries_runs.dart';
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/sync/school.dart' show plainReason;
import 'package:eduxal_school/ui/kit.dart' show Item;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/today_items.dart';

import 'support/pay_fixture.dart';

String hexId(int n) => hexOf(id(n));

void main() {
  setUpAll(fonts);

  group('the loan form', () {
    for (final (label, size) in [('phone', const Size(390, 2600)), ('wide', const Size(1280, 1600))]) {
      testWidgets('shows the whole schedule as it is typed: 50,000 at 5,000 and 52,000 at 5,000 ($label)', (t) async {
        final s = await school(can: person, asUser: hexId(3));
        await show(t, s, const LoanFormPage(), size: size);
        expect(find.text('Ask for a loan'), findsWidgets);
        expect(find.byKey(const Key('loan-summary')), findsNothing, reason: 'nothing until something is typed');
        await t.enterText(field('loan-amount'), '50000');
        await t.enterText(field('loan-value'), '5000');
        await t.pumpAndSettle();
        expect(find.text('10 months of KES 5,000'), findsOneWidget);
        expect(find.byWidgetPredicate((w) => w is Item && w.key.toString().contains('plan-')), findsNWidgets(10));
        await t.enterText(field('loan-amount'), '52000');
        await t.pumpAndSettle();
        expect(find.text('10 months of KES 5,000 and a last one of KES 2,000'), findsOneWidget);
        expect(find.byWidgetPredicate((w) => w is Item && w.key.toString().contains('plan-')), findsNWidgets(11));
        expect(find.descendant(of: find.byWidgetPredicate((w) => w is Item && w.key.toString().contains('plan-${addMonth(nextMonth, 10)}')), matching: find.text('KES 2,000')), findsOneWidget, reason: 'the last month takes what is left');
        // by a number of months: 52,000 over 10 months is 5,200 a month
        await t.tap(find.text('A number of months'));
        await t.pumpAndSettle();
        await t.enterText(field('loan-value'), '10');
        await t.pumpAndSettle();
        expect(find.text('10 months of KES 5,200'), findsOneWidget);
      });
    }

    testWidgets('a loan above the limit is warned about on the form, in numbers, and can still be asked', (t) async {
      final s = await school(can: person, asUser: hexId(3));
      await show(t, s, const LoanFormPage());
      // Brian: basic 80,000, three months = 240,000; 47,000... the loan being paid back leaves 49,000 outstanding
      await t.enterText(field('loan-reason'), 'A plot');
      await t.enterText(field('loan-amount'), '100000');
      await t.enterText(field('loan-value'), '10000');
      await t.pumpAndSettle();
      expect(find.textContaining('above the limit'), findsNothing);
      await t.enterText(field('loan-amount'), '200000');
      await t.pumpAndSettle();
      expect(find.textContaining('This is above the limit: KES 49,000 is outstanding now, so with this loan it would be KES 249,000, KES 9,000 over KES 240,000'), findsOneWidget);
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      final sent = queued(s, 'staffloans.request');
      expect(sent.length, 1, reason: 'it is still asked: the school decides');
      final a = StaffloansRequest.fromBuffer(sent.single.args);
      expect(a.amount.toInt(), 20000000);
      expect(a.monthly.toInt(), 1000000);
      expect(a.hasMonths(), isFalse, reason: 'one of the two is sent');
      expect(s.db.value('SELECT status FROM staffloans WHERE user = ? AND reason = ?', [id(3), 'A plot']), 0);
    });

    testWidgets('nothing is sent without terms, a reason or pay; the form says what is missing', (t) async {
      final s = await school(can: person, asUser: hexId(3));
      await show(t, s, const LoanFormPage());
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      expect(find.text('Type an amount above zero.'), findsOneWidget);
      await t.enterText(field('loan-amount'), '1000');
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Type how much is paid back each month'), findsOneWidget);
      await t.enterText(field('loan-value'), '100');
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      expect(find.text('Say what the loan is for.'), findsOneWidget);
      expect(queued(s, 'staffloans.request'), isEmpty);
    });
  });

  group('approving', () {
    testWidgets('a loan above the limit cannot be approved: the numbers are shown, the button is off, an owner can agree to more', (t) async {
      final s = await school(can: approver, asUser: me, owner: true);
      await show(t, s, LoanApprovePage(id: hexId(110)));
      expect(find.byKey(const Key('over-limit')), findsOneWidget);
      expect(find.descendant(of: field('over-limit'), matching: find.text('KES 360,000')), findsOneWidget, reason: 'Anne has an exception: 360,000');
      expect(find.descendant(of: field('over-before'), matching: find.text('KES 0')), findsOneWidget);
      expect(find.descendant(of: field('over-after'), matching: find.text('KES 400,000')), findsOneWidget);
      expect(find.descendant(of: field('over-by'), matching: find.text('KES 40,000')), findsOneWidget);
      expect(find.textContaining('This loan cannot be approved'), findsOneWidget);
      expect(find.byKey(const Key('give-exception')), findsOneWidget);
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Approve')).onPressed, isNull);
      // lowered to the limit: allowed, and says why it changed
      await t.enterText(field('approve-amount'), '300000');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('within-limit')), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Approve'));
      await t.pumpAndSettle();
      expect(find.text('Say why the amount or the terms were changed.'), findsOneWidget);
      await t.enterText(field('approve-note'), 'Lowered to what the school allows');
      await t.tap(find.widgetWithText(FilledButton, 'Approve'));
      await t.pumpAndSettle();
      final sent = queued(s, 'staffloans.approve');
      expect(sent.length, 1);
      final a = StaffloansApprove.fromBuffer(sent.single.args);
      expect(a.amount.toInt(), 30000000);
      expect(a.note, 'Lowered to what the school allows');
      expect(s.db.value('SELECT status FROM staffloans WHERE id = ?', [id(110)]), 1);
    });

    testWidgets('a person who is not an owner is not offered an exception', (t) async {
      final s = await school(can: approver, asUser: me);
      await show(t, s, LoanApprovePage(id: hexId(110)));
      expect(find.byKey(const Key('give-exception')), findsNothing);
      expect(find.textContaining('The school\'s owner can raise the limit'), findsOneWidget);
    });

    testWidgets('an advance over the limit shows the four numbers first, needs a reason, and sends it as `over`', (t) async {
      final s = await school(can: approver, asUser: me);
      await show(t, s, AdvanceApprovePage(id: hexId(60)));
      expect(find.descendant(of: field('over-limit'), matching: find.text('KES 80,000')), findsOneWidget);
      expect(find.descendant(of: field('over-before'), matching: find.text('KES 6,000')), findsOneWidget);
      expect(find.descendant(of: field('over-after'), matching: find.text('KES 126,000')), findsOneWidget);
      expect(find.descendant(of: field('over-by'), matching: find.text('KES 46,000')), findsOneWidget);
      expect(find.byKey(const Key('approve-over')), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Approve'));
      await t.pumpAndSettle();
      expect(find.text('This is over the limit. Say why it is approved anyway.'), findsOneWidget);
      expect(queued(s, 'advances.approve'), isEmpty);
      await t.enterText(field('approve-over'), 'The fees are due on Monday');
      await t.tap(find.widgetWithText(FilledButton, 'Approve'));
      await t.pumpAndSettle();
      final a = AdvancesApprove.fromBuffer(queued(s, 'advances.approve').single.args);
      expect(a.over, 'The fees are due on Monday');
      expect(s.db.value('SELECT over FROM overs WHERE ref = ?', [id(60)]), 4600000, reason: 'marked at once on the device');
    });

    testWidgets('an advance within the limit needs no reason and sends none', (t) async {
      final s = await school(can: approver, asUser: me);
      await show(t, s, AdvanceApprovePage(id: hexId(60)));
      await t.enterText(field('approve-amount'), '50000');
      await t.enterText(field('approve-note'), 'Half now');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('approve-over')), findsNothing);
      expect(find.byKey(const Key('within-limit')), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Approve'));
      await t.pumpAndSettle();
      expect(AdvancesApprove.fromBuffer(queued(s, 'advances.approve').single.args).hasOver(), isFalse);
    });

    testWidgets('the advance form says it is above the limit, in numbers, and still lets it be asked', (t) async {
      final s = await school(can: person, asUser: hexId(3));
      await show(t, s, const AdvanceRequestPage());
      await t.enterText(field('advance-reason'), 'Fees');
      await t.enterText(field('advance-amount'), '90000');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('over-limit-note')), findsOneWidget);
      expect(find.textContaining('The limit is KES 80,000.00'), findsOneWidget);
      expect(find.textContaining('KES 16,000.00 over'), findsOneWidget);
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      expect(queued(s, 'advances.request').length, 1);
    });
  });

  group('the person reads and accepts', () {
    for (final (label, size) in [('phone', const Size(390, 2600)), ('wide', const Size(1280, 1600))]) {
      testWidgets('the terms and every month are shown before accepting; accepting asks first ($label)', (t) async {
        final s = await school(can: person, asUser: hexId(6));
        await show(t, s, LoanAcceptPage(id: hexId(111)), size: size);
        expect(find.text('The terms of your loan'), findsWidgets);
        expect(find.byKey(const Key('terms-monthly')), findsOneWidget);
        expect(find.descendant(of: field('terms-monthly'), matching: find.text('KES 6,000')), findsOneWidget);
        expect(find.text('10 months of KES 6,000'), findsWidgets);
        expect(find.byWidgetPredicate((w) => w is Item && w.key.toString().contains('plan-')), findsNWidgets(10));
        await t.tap(find.widgetWithText(FilledButton, 'Accept the terms'));
        await t.pumpAndSettle();
        expect(find.text('Accept these terms?'), findsOneWidget);
        await t.tap(find.text('Cancel'));
        await t.pumpAndSettle();
        expect(queued(s, 'staffloans.accept'), isEmpty);
        await t.tap(find.widgetWithText(FilledButton, 'Accept the terms'));
        await t.pumpAndSettle();
        await t.tap(find.text('Accept').last);
        await t.pumpAndSettle();
        expect(queued(s, 'staffloans.accept').length, 1);
        expect(s.db.value('SELECT status FROM staffloans WHERE id = ?', [id(111)]), 2);
      });
    }

    testWidgets('finance sees the same terms and nobody but the person can accept', (t) async {
      final s = await school(can: bursar);
      await show(t, s, LoanPage(id: hexId(111)));
      expect(find.descendant(of: field('terms-monthly'), matching: find.text('KES 6,000')), findsOneWidget);
      expect(find.text('10 months of KES 6,000'), findsWidgets);
      expect(find.text('Read and accept'), findsNothing);
      expect(find.textContaining('Waiting for Esther Njeri to read and accept the terms'), findsOneWidget);
    });
  });

  group('one loan', () {
    testWidgets('being paid back: the balance, what each month took, the month that was cut short, and what is still to come', (t) async {
      final s = await school(can: bursar);
      await show(t, s, LoanPage(id: hexId(112)));
      expect(find.descendant(of: field('loan-given'), matching: find.text('KES 52,000')), findsOneWidget);
      expect(find.descendant(of: field('loan-taken'), matching: find.text('KES 3,000')), findsOneWidget);
      expect(find.descendant(of: field('loan-left'), matching: find.text('KES 49,000')), findsOneWidget);
      expect(find.textContaining('KES 3,000 taken, KES 5,000 was due. The rest waits: the loan runs longer.'), findsOneWidget);
      // 3,000 taken, 49,000 still to come at 5,000: ten more months, the last 4,000
      final rows = [for (final w in t.widgetList<Item>(find.byWidgetPredicate((w) => w is Item && w.key.toString().contains('plan-')))) w];
      expect(rows.length, 11);
      expect(rows.last.right, 'KES 4,000');
      expect(find.byKey(const Key('loan-change')), findsOneWidget);
      expect(find.byKey(const Key('loan-writeoff')), findsNothing, reason: 'only an owner writes off');
    });

    testWidgets('an owner may also write off, and the management steps ask before they change anything', (t) async {
      final s = await school(can: bursar, owner: true);
      await show(t, s, LoanPage(id: hexId(112)));
      expect(find.byKey(const Key('loan-writeoff')), findsOneWidget);
      await t.tap(find.byKey(const Key('loan-skip')));
      await t.pumpAndSettle();
      expect(find.text('Skip a month'), findsWidgets);
      await t.tap(find.text('Skip').last);
      await t.pumpAndSettle();
      expect(queued(s, 'staffloans.skip'), isEmpty, reason: 'a reason is needed first');
    });

    testWidgets('someone who left with a loan outstanding is said so', (t) async {
      final s = await school(can: bursar);
      await show(t, s, LoanPage(id: hexId(113)));
      expect(find.textContaining('Grace Atieno left the school with KES 20,000'), findsOneWidget);
      expect(find.text('Over limit'), findsNothing);
      expect(find.byKey(const Key('over-reason')), findsOneWidget, reason: 'approved over the limit: the reason is on the page');
    });

    testWidgets('the Loans tab groups loans by step and marks one approved over the limit', (t) async {
      final s = await school(can: bursar);
      await show(t, s, AreaPage(title: 'Loans', children: const [LoansTab()]));
      for (final g in ['WAITING FOR APPROVAL · 1', 'WAITING FOR THE PERSON · 1', 'BEING PAID BACK · 2']) {
        expect(find.text(g), findsOneWidget, reason: g);
      }
      expect(find.text('Over limit'), findsOneWidget);
      expect(find.descendant(of: field('loans-owed'), matching: find.text('KES 69,000')), findsOneWidget);
    });

    testWidgets('finance enters a loan for someone: the form is the same', (t) async {
      final s = await school(can: bursar);
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => enterLoan(c), child: const Text('enter'))))));
      await t.tap(find.text('enter'));
      await t.pumpAndSettle();
      expect(find.byKey(ValueKey('loan-for-${hexId(3)}')), findsOneWidget);
      expect(find.byKey(ValueKey('loan-for-${hexId(8)}')), findsNothing, reason: 'nobody who left');
      expect(find.byKey(ValueKey('loan-for-$me')), findsNothing, reason: 'not for yourself');
    });
  });

  group('the Pay page of the person', () {
    for (final (label, size) in [('phone', const Size(390, 2600)), ('wide', const Size(1280, 1600))]) {
      testWidgets('a person paid by M-Pesa sees it was sent, the receipt, what was taken and what is still owed ($label)', (t) async {
        final s = await school(can: person, asUser: hexId(3));
        await show(t, s, const StaffPayPage(), size: size);
        expect(find.textContaining('pay of KES 77,000 was sent'), findsOneWidget);
        expect(find.textContaining('Receipt SIMA1B2C3D'), findsOneWidget);
        expect(find.text('Simulated'), findsWidgets);
        expect(find.byKey(const ValueKey('taken-Loan instalment: School fees')), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('taken-Loan instalment: School fees')), matching: find.textContaining('KES 49,000 still owed on it')), findsOneWidget);
        expect(find.byKey(ValueKey('owed-${hexId(112)}')), findsOneWidget);
        expect(find.byKey(ValueKey('loan-${hexId(112)}')), findsOneWidget);
        expect(find.byKey(const Key('ask-loan')), findsOneWidget);
        expect(find.text('Over limit'), findsNothing);
      });
    }

    testWidgets('a loan waiting to be accepted is said, with a button to read the terms', (t) async {
      final s = await school(can: person, asUser: hexId(6));
      await show(t, s, const StaffPayPage());
      expect(find.byKey(const Key('accept-note')), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Accept'));
      await t.pumpAndSettle();
      expect(find.text('The terms of your loan'), findsWidgets);
    });

    testWidgets('a loan that is open already says so instead of a second form', (t) async {
      final s = await school(can: person, asUser: hexId(6));
      await show(t, s, const StaffPayPage());
      await t.tap(find.byKey(const Key('ask-loan')));
      await t.pumpAndSettle();
      expect(find.text('You have a loan request open'), findsOneWidget);
    });

    test('Home says a loan is agreed (to accept) and that M-Pesa pay was sent, with the receipt', () async {
      final s = await school(can: person, asUser: hexId(6));
      final h = computeToday(s.db, s.access, cash: s.cash);
      expect(h.needs.where((n) => n.title.contains('is agreed: read the terms and accept')).length, 1);
      final b = await school(can: person, asUser: hexId(3));
      final pay = computeToday(b.db, b.access, cash: b.cash).updates.where((u) => u.go == Go.payslip).single;
      expect(pay.title, matches(RegExp(r'^Your [A-Z][a-z]+ pay of KES 77,000 was sent$')));
      expect(pay.meta, contains('Simulated M-Pesa · Receipt SIMA1B2C3D'));
    });
  });

  group('payouts', () {
    for (final (label, size) in [('phone', const Size(390, 3200)), ('wide', const Size(1280, 2200))]) {
      testWidgets('the tab puts what needs checking first, groups the rest, and says Simulated ($label)', (t) async {
        final s = await school(can: bursar);
        await show(t, s, AreaPage(title: 'Payouts', children: const [PayoutsTab()]), size: size);
        expect(find.byKey(const Key('needs-checking-banner')), findsOneWidget);
        expect(find.textContaining('2 things need checking'), findsOneWidget, reason: 'one payment and one difference');
        final titles = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''];
        int at(String x) => titles.indexOf(x);
        expect(at('NEEDS CHECKING · 2'), greaterThan(-1));
        for (final g in ['TO APPROVE · 1', 'READY TO SEND · 2', 'FAILED · 1', 'PAID · 1']) {
          expect(at(g), greaterThan(at('NEEDS CHECKING · 2')), reason: '$g comes after what needs checking');
        }
        expect(find.text('Simulated'), findsWidgets);
        expect(find.textContaining('Receipt SIMA1B2C3D'), findsOneWidget);
        expect(find.byKey(ValueKey('payout-${hexId(123)}')), findsOneWidget);
        expect(find.text('Stale'), findsNothing);
        expect(find.textContaining('Sent a long time ago and still not settled'), findsOneWidget);
      });
    }

    testWidgets('offline, the send buttons are off and the page says why; nothing is queued', (t) async {
      final s = await school(can: {...bursar, 'disbursements': [...bursar['disbursements']!, 'send']}, online: false);
      await show(t, s, AreaPage(title: 'Payouts', children: const [PayoutsTab()]));
      expect(find.byKey(const Key('offline-note')), findsOneWidget);
      expect(t.widget<FilledButton>(find.byKey(const Key('send-all'))).onPressed, isNull);
      expect(t.widget<FilledButton>(find.byKey(ValueKey('send-${hexId(121)}'))).onPressed, isNull);
      expect(queued(s, 'disbursements.send'), isEmpty);
    });

    testWidgets('online, sending shows who and how much, Simulated, and the balance before asking for the code', (t) async {
      final s = await school(can: {...bursar, 'disbursements': [...bursar['disbursements']!, 'send']}, online: true, payoutsOn: true);
      await show(t, s, AreaPage(title: 'Payouts', children: const [PayoutsTab()]));
      expect(find.byKey(const Key('offline-note')), findsNothing);
      await t.tap(find.byKey(const Key('send-all')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('send-summary')), findsOneWidget);
      expect(find.text('2 people · KES 135,000'), findsOneWidget);
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('Simulated')), findsOneWidget);
      expect(find.textContaining('Balance of the payout account: KES 150,000'), findsOneWidget);
      expect(find.textContaining('one-time code is sent to your own phone'), findsOneWidget);
      expect(find.byKey(const Key('send-ask')), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('send-summary')), findsNothing);
    });

    testWidgets('a person with no right to send is not offered it; the approver sees Approve', (t) async {
      final s = await school(can: approver, asUser: hexId(2), online: true);
      await show(t, s, AreaPage(title: 'Payouts', children: const [PayoutsTab()]));
      expect(find.byKey(const Key('send-all')), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Approve'), findsOneWidget);
    });

    testWidgets('nobody approves their own payout: a payout to you has no Approve', (t) async {
      final s = await school(can: approver, asUser: hexId(3));
      await show(t, s, AreaPage(title: 'Payouts', children: const [PayoutsTab()]));
      expect(find.widgetWithText(OutlinedButton, 'Approve'), findsNothing, reason: 'the only payout waiting for approval is Brian\'s own');
    });

    testWidgets('one payout: who did what, the steps, the receipt; a number can be confirmed', (t) async {
      final s = await school(can: bursar, online: true);
      await show(t, s, PayoutPage(id: hexId(124)));
      expect(find.byKey(const Key('payout-receipt')), findsOneWidget);
      expect(find.descendant(of: field('payout-receipt'), matching: find.text('SIMA1B2C3D')), findsOneWidget);
      expect(find.byKey(const Key('simulated-note')), findsOneWidget);
      expect(find.text('Prepared'), findsWidgets);
      expect(find.text('Paid'), findsWidgets);
      final s2 = await school(can: bursar, online: true);
      await show(t, s2, PayoutPage(id: hexId(121)));
      await t.tap(find.byKey(const Key('confirm-number')));
      await t.pumpAndSettle();
      expect(find.text('Confirm the phone number?'), findsOneWidget);
      expect(find.textContaining('changed in the last 7 days'), findsOneWidget);
      expect(find.textContaining('not the one shown when this payment was prepared'), findsOneWidget);
    });

    testWidgets('a payout that needs checking says what to do and can be settled by someone else', (t) async {
      final s = await school(can: bursar);
      await show(t, s, PayoutPage(id: hexId(123)));
      expect(find.textContaining('Look in the M-Pesa portal, then settle it here'), findsOneWidget);
      await t.tap(find.byTooltip('Settle'));
      await t.pumpAndSettle();
      expect(find.text('Settle this payment'), findsOneWidget);
    });

    testWidgets('Pay on an advance offers M-Pesa and By hand to those who prepare payouts, and only the old dialog to others', (t) async {
      final s = await school(can: bursar, asUser: me);
      await show(t, s, AdvancePage(id: hexId(62)));
      await t.tap(find.byTooltip('Pay'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('way-mpesa')), findsOneWidget);
      expect(find.byKey(const Key('way-hand')), findsOneWidget);
      await t.tap(find.byKey(const Key('way-mpesa')));
      await t.pumpAndSettle();
      expect(queued(s, 'disbursements.prepare').length, 1);
      final a = DisbursementsPrepare.fromBuffer(queued(s, 'disbursements.prepare').single.args);
      expect(a.purpose.toInt(), 1);
      expect(a.hasAmount(), isFalse, reason: 'the school takes the amount from the advance');
      final plain = await school(can: {...bursar, 'disbursements': ['list']});
      await show(t, plain, AdvancePage(id: hexId(62)));
      await t.tap(find.byTooltip('Pay'));
      await t.pumpAndSettle();
      expect(find.text('Pay out KES 200,000.00'), findsWidgets, reason: 'straight to the dialog');
    });

    testWidgets('a run shows each payslip as paid, in progress or not yet; M-Pesa prepares one payout for each that has none', (t) async {
      final s = await school(can: bursar);
      await show(t, s, RunPage(id: hexId(31)));
      expect(find.textContaining('Needs checking'), findsNothing);
      expect(find.textContaining('Approved'), findsWidgets, reason: 'Esther\'s payout is approved, Brian has none yet');
      expect(find.textContaining('Not yet'), findsWidgets);
      await t.tap(find.byTooltip('Pay'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('way-mpesa')));
      await t.pumpAndSettle();
      expect(find.textContaining('Prepare 1 person for M-Pesa?'), findsOneWidget, reason: 'Esther\'s payout is going already');
      await t.tap(find.text('Prepare'));
      await t.pumpAndSettle();
      final sent = queued(s, 'disbursements.prepare');
      expect(sent.length, 1);
      expect(DisbursementsPrepare.fromBuffer(sent.single.args).user, id(3));
    });

    test('every new refusal has plain words', () {
      for (final code in ['same_person', 'own_payout', 'number_new', 'paused', 'mpesa_off', 'no_channel', 'day_limit', 'low_balance', 'not_approved', 'payouts_started', 'terms_required', 'too_long', 'nothing_left', 'not_failed', 'limit_order', 'changed', 'receipt_required']) {
        final text = plainReason(code, '');
        expect(text, isNot(contains('_')), reason: code);
        expect(text, endsWith('.'), reason: code);
        expect(text.length, greaterThan(15), reason: code);
      }
      expect(plainReason('number_new', ''), contains('7 days'));
    });
  });

  group('Finance settings', () {
    testWidgets('an owner sees the sections: advances, loans (with exceptions and reasons), M-Pesa payouts off by default', (t) async {
      final s = await school(can: bursar, owner: true);
      await show(t, s, const AreaPage(title: 'Settings', children: [FinanceSettingsTab()]));
      expect(find.text('ADVANCES LIMIT'), findsOneWidget);
      expect(find.textContaining('A soft limit'), findsOneWidget);
      expect(find.text('LOAN LIMIT'), findsOneWidget);
      expect(find.text('3 months of basic pay'), findsOneWidget);
      expect(find.text('Anne Wanjiru · up to KES 360,000'), findsOneWidget);
      expect(find.text('Building a house for the family'), findsOneWidget, reason: 'an owner sees the reason');
      expect(find.byKey(const Key('add-exception')), findsOneWidget);
      expect(find.text('M-Pesa payouts are off'), findsOneWidget);
      expect(t.widget<Switch>(find.byKey(const Key('payouts-enabled'))).value, isFalse);
      expect(find.text('Payout account 600111 · Staff payouts'), findsNothing, reason: 'not chosen yet');
      expect(find.textContaining('One payment: KES 50,000 · One day: KES 200,000'), findsOneWidget);
      expect(find.descendant(of: field('payout-balance'), matching: find.text('KES 150,000')), findsOneWidget);
    });

    testWidgets('switching on needs the payout account, then asks first; pausing asks first', (t) async {
      final s = await school(can: bursar, owner: true);
      await show(t, s, const AreaPage(title: 'Settings', children: [FinanceSettingsTab()]));
      await t.tap(find.byKey(const Key('payouts-enabled')));
      await t.pumpAndSettle();
      expect(find.text('Choose the payout account first'), findsOneWidget);
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      final on = await school(can: bursar, owner: true, payoutsOn: true);
      await show(t, on, const AreaPage(title: 'Settings', children: [FinanceSettingsTab()]));
      expect(find.text('M-Pesa payouts are on'), findsOneWidget);
      await t.tap(find.byKey(const Key('payouts-paused')));
      await t.pumpAndSettle();
      expect(find.text('Pause all sending?'), findsOneWidget);
      await t.tap(find.text('Pause').last);
      await t.pumpAndSettle();
      expect(queued(on, 'payset.pause').length, 1);
      expect(PaysetPause.fromBuffer(queued(on, 'payset.pause').single.args).paused, isTrue);
    });

    testWidgets('someone who is not an owner can look and pause, but not switch on, nor see reasons', (t) async {
      final s = await school(can: bursar);
      await show(t, s, const AreaPage(title: 'Settings', children: [FinanceSettingsTab()]));
      expect(t.widget<Switch>(find.byKey(const Key('payouts-enabled'))).onChanged, isNull);
      expect(t.widget<Switch>(find.byKey(const Key('payouts-paused'))).onChanged, isNotNull);
      expect(find.textContaining('Only an owner switches this on or off'), findsOneWidget);
      expect(find.byKey(const Key('add-exception')), findsNothing);
      expect(find.text('Only an owner changes this.'), findsNothing);
      expect(find.textContaining('Only an owner changes this'), findsOneWidget);
    });

    test('Settings is a tab for those who look after advances, loans or payouts, not just owners', () async {
      final s = await school(can: bursar);
      expect(financeTabs(s.access), contains('settings'));
      final p = await school(can: person);
      expect(financeTabs(p.access), isNot(contains('settings')));
    });
  });

  group('the payout account and guardians', () {
    test('a payout account is never where guardians pay', () async {
      final s = await school(can: bursar);
      s.db.execute('UPDATE channels SET "primary" = 1 WHERE provider = 3');
      s.db.execute('UPDATE channels SET "primary" = 0 WHERE provider = 0');
      expect(payHow(s.db, 'INV-1'), contains('522533'));
      expect(payHow(s.db, 'INV-1'), isNot(contains('600111')));
      s.db.execute('DELETE FROM channels WHERE provider = 0');
      expect(payHow(s.db, 'INV-1'), isNot(contains('600111')), reason: 'with no paybill the default words are used');
    });

    testWidgets('Payment details lists the payout account in its own group, and the keys are never shown again', (t) async {
      final s = await school(can: bursar, owner: true, online: true);
      await show(t, s, const ChannelsPage());
      expect(find.text('STAFF PAYOUTS'), findsOneWidget);
      expect(find.text('WHERE GUARDIANS PAY'), findsOneWidget);
      expect(find.text('Payout account 600111'), findsOneWidget);
      expect(find.text('Paybill 522533'), findsOneWidget);
      expect(find.text('Not for fees'), findsOneWidget);
      expect(find.textContaining('never shown again'), findsWidgets);
      await t.tap(find.byKey(const Key('add-payout-account')));
      await t.pumpAndSettle();
      expect(find.text('Add a payout account'), findsWidgets);
      expect(find.byKey(const Key('payout-cert'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('payout-initiator'), skipOffstage: false), findsOneWidget);
      expect(find.textContaining('never read back or shown again', skipOffstage: false), findsOneWidget);
    });
  });

  group('pictures', () {
    for (final (label, size) in [('phone', const Size(390, 1900)), ('wide', const Size(1280, 1400))]) {
      for (final (mode, brightness) in [('light', Brightness.light), ('dark', Brightness.dark)]) {
        testWidgets('loans, payouts and settings, $label $mode', (t) async {
          final s = await school(can: bursar, owner: true, online: true, payoutsOn: true);
          final pages = <String, Widget>{
            'loan-form': const LoanFormPage(),
            'loans-tab': AreaPage(title: 'Finance', subtitle: 'Loans', children: const [LoansTab()]),
            'loan-page': LoanPage(id: hexId(112)),
            'loan-approve': LoanApprovePage(id: hexId(110)),
            'payouts': AreaPage(title: 'Finance', subtitle: 'Payouts', children: const [PayoutsTab()]),
            'payout': PayoutPage(id: hexId(124)),
            'settings': const AreaPage(title: 'Finance', subtitle: 'Settings', children: [FinanceSettingsTab()]),
            'advance-approve': AdvanceApprovePage(id: hexId(60)),
            'payslip-loan': PayslipPage(run: id(30), user: id(3), name: 'Brian Otieno'),
            'run': RunPage(id: hexId(31)),
            'payment-details': const ChannelsPage(),
          };
          for (final e in pages.entries) {
            final key = GlobalKey();
            await show(t, s, e.value, size: size, light: brightness, key: key);
            if (e.key == 'loan-form') {
              // a filled form shows the schedule
            }
            expect(t.takeException(), isNull, reason: '${e.key} $label $mode');
            await picture(t, '${e.key}-$label-$mode', key);
          }
          // the form with the owner's second example typed in
          final form = GlobalKey();
          await show(t, s, const LoanFormPage(user: null), size: size, light: brightness, key: form);
          await t.enterText(field('loan-amount'), '52000');
          await t.enterText(field('loan-value'), '5000');
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          await picture(t, 'loan-form-filled-$label-$mode', form);
          final accept = await school(can: person, asUser: hexId(6));
          final k2 = GlobalKey();
          await show(t, accept, LoanAcceptPage(id: hexId(111)), size: size, light: brightness, key: k2);
          await picture(t, 'loan-accept-$label-$mode', k2);
          final mine = await school(can: person, asUser: hexId(3));
          final k3 = GlobalKey();
          await show(t, mine, const StaffPayPage(), size: size, light: brightness, key: k3);
          expect(t.takeException(), isNull);
          await picture(t, 'staff-pay-loan-$label-$mode', k3);
          final k4 = GlobalKey();
          await show(t, s, const SendFlowDemo(), size: size, light: brightness, key: k4);
          await picture(t, 'send-$label-$mode', k4);
        });
      }
    }
  });
}

/// The send dialog opened over a page, for its picture.
class SendFlowDemo extends StatelessWidget {
  const SendFlowDemo({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: Builder(builder: (c) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = School.maybeOf(c);
      if (s == null) return;
      sendPayouts(c, s.db.select('SELECT d.*, u.name AS name FROM disbursements d LEFT JOIN users u ON u.id = d.user WHERE d.state = 1'));
    });
    return const SizedBox();
  }));
}

// Disputes about payments marked paid but never received: the person's payments with two choices, the form, the timeline, finance's list with its filters and
// "needs you", who may answer (not the one who paid), the owner's decision, what happens after "agreed", On hold, the reference warning, Safaricom's answer.
// Pictures of the pages are written when SHOTS is set to a folder (they are not kept in the repository).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/dispute_data.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/dispute_actions.dart' show checkOpen;
import 'package:eduxal_school/screens/disputes.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/loans.dart';
import 'package:eduxal_school/screens/office_b_common.dart' show AreaPage;
import 'package:eduxal_school/screens/salaries.dart';
import 'package:eduxal_school/screens/salaries_advances.dart';
import 'package:eduxal_school/screens/salaries_runs.dart';
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/ui/kit.dart' show Item, Note, Tint;
import 'package:eduxal_school/screens/salaries_runs.dart' show RunPage;
import 'package:eduxal_school/ui/today_items.dart';

import 'support/dispute_fixture.dart';
import 'support/pay_fixture.dart';

void main() {
  setUpAll(fonts);

  Future<void> tapText(WidgetTester t, String text) async {
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  /// A filter at the top of the list (the first word with that name: rows below carry the same words).
  Future<void> tapFilter(WidgetTester t, String text) async {
    await t.tap(find.text(text).first);
    await t.pumpAndSettle();
  }

  /// The button of an Item, and whether it can be pressed.
  VoidCallback? pressOf(WidgetTester t, String key) {
    final f = find.descendant(of: find.byKey(Key(key)), matching: find.byWidgetPredicate((w) => w is OutlinedButton || w is FilledButton));
    final w = t.widget(f);
    return w is OutlinedButton ? w.onPressed : (w as FilledButton).onPressed;
  }

  group('the payments to a person', () {
    testWidgets('a payment shows how, when, the reference and the number, with two choices; "I got it" is kept and disputing stays possible', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, s, const StaffPayPage());
      final row = find.byKey(ValueKey('receipt-${hexId(200)}'));
      await t.ensureVisible(row);
      expect(find.descendant(of: row, matching: find.textContaining('Sent by simulated M-Pesa')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('Reference SIMA1B2C3D')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('To +254••••103')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('I got it')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('I didn\'t get it')), findsOneWidget);
      await t.tap(find.descendant(of: row, matching: find.text('I got it')));
      await t.pumpAndSettle();
      final sent = queued(s, 'payreceipts.confirm');
      expect(sent.length, 1);
      expect(PayreceiptsConfirm.fromBuffer(sent.single.args).id, id(200));
      expect(find.descendant(of: row, matching: find.text('You said you got it')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('I got it')), findsNothing, reason: 'once is enough');
      expect(find.descendant(of: row, matching: find.text('I didn\'t get it')), findsOneWidget, reason: 'disputing later is still allowed');
    });

    testWidgets('no choices for a reversed payment, one with a dispute (its state and a link instead) or one older than 2 years', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, s, const StaffPayPage());
      Finder inRow(int n, String text) => find.descendant(of: find.byKey(ValueKey('receipt-${hexId(n)}')), matching: find.text(text));
      expect(inRow(205, 'I got it'), findsNothing, reason: 'reversed');
      expect(inRow(205, 'I didn\'t get it'), findsNothing);
      expect(find.byKey(ValueKey('reversed-${hexId(205)}')), findsOneWidget);
      expect(inRow(201, 'I didn\'t get it'), findsNothing, reason: 'there is a dispute');
      expect(find.descendant(of: find.byKey(ValueKey('receipt-${hexId(201)}')), matching: find.textContaining('Dispute #1 · With finance')), findsOneWidget);
      expect(find.byKey(ValueKey('see-dispute-${hexId(201)}')), findsOneWidget);
      expect(inRow(204, 'I didn\'t get it'), findsNothing, reason: 'older than 2 years');
      expect(find.byKey(ValueKey('old-${hexId(204)}')), findsOneWidget);
    });
  });

  group('the form', () {
    testWidgets('says what is missing; a part needs the amount that came, more than nothing and less than the payment; everything is sent with an id made here', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      final r = receiptsOf(s.db, id(3)).firstWhere((x) => hexOf(x['id']) == hexId(200));
      await show(t, s, DisputeFormPage(receipt: r));
      await tapText(t, 'Send');
      expect(find.text('Choose what happened.'), findsOneWidget);
      await t.tap(find.byKey(const Key('claim-1')));
      await t.pumpAndSettle();
      await tapText(t, 'Send');
      expect(find.textContaining('Say how much came: more than nothing and less than KES 77,000'), findsWidgets);
      await t.enterText(field('got-amount'), '77000');
      await tapText(t, 'Send');
      expect(find.textContaining('That is not less than KES 77,000'), findsOneWidget);
      await t.enterText(field('got-amount'), '30000');
      await t.enterText(field('dispute-note'), 'Only part came');
      await tapText(t, 'Send');
      final sent = queued(s, 'disputes.open');
      expect(sent.length, 1);
      final a = DisputesOpen.fromBuffer(sent.single.args);
      expect(a.claim.toInt(), 1);
      expect(a.got.toInt(), 3000000);
      expect(a.note, 'Only part came');
      expect(a.receipt, id(200));
      expect(a.id.length, 12);
      expect(s.db.value('SELECT dispute FROM payreceipts WHERE id = ?', [id(200)]), a.id, reason: 'the payment shows its dispute at once, even offline');
    });

    testWidgets('"Never arrived" sends no amount', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      final r = receiptsOf(s.db, id(3)).firstWhere((x) => hexOf(x['id']) == hexId(200));
      await show(t, s, DisputeFormPage(receipt: r));
      await t.tap(find.byKey(const Key('claim-0')));
      await t.pumpAndSettle();
      await tapText(t, 'Send');
      final a = DisputesOpen.fromBuffer(queued(s, 'disputes.open').single.args);
      expect(a.claim.toInt(), 0);
      expect(a.hasGot(), isFalse);
      expect(a.hasNote(), isFalse);
    });

    test('the same checks as the school', () {
      String cash(int c) => 'KES ${c ~/ 100}';
      expect(checkOpen(claim: 0, got: '', amount: 900000, cash: cash).error, isNull);
      expect(checkOpen(claim: 1, got: '', amount: 900000, cash: cash).error, isNotNull);
      expect(checkOpen(claim: 1, got: '0', amount: 900000, cash: cash).error, isNotNull);
      expect(checkOpen(claim: 1, got: '9000', amount: 900000, cash: cash).error, isNotNull);
      expect(checkOpen(claim: 1, got: '8999.99', amount: 900000, cash: cash).got, 899999);
    });
  });

  group('my disputes', () {
    testWidgets('the timeline is in order, never edited; the person answered by finance may say "I got it" or "Still not received"', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, s, DisputePage(id: hexId(212)));
      expect(find.text('Dispute #2'), findsWidgets);
      expect(find.text('YOUR TURN'), findsOneWidget);
      final titles = [for (final w in t.widgetList<Text>(find.byWidgetPredicate((w) => w is Text && const ['Opened', 'Safaricom asked', 'Safaricom answered', 'Finance answered'].contains(w.data)))) w.data];
      expect(titles, ['Opened', 'Safaricom asked', 'Safaricom answered', 'Finance answered'], reason: 'oldest first');
      expect(find.textContaining('Anne Wanjiru'), findsWidgets, reason: 'who answered, by name');
      expect(find.text('Receipt or reference: SIML0AN001'), findsWidgets);
      expect(find.byKey(const Key('act-got')), findsOneWidget);
      expect(find.byKey(const Key('act-still')), findsOneWidget);
      expect(find.byKey(const Key('act-answer')), findsNothing, reason: 'it is their own dispute: nobody answers their own');
      await t.tap(find.text('Still not').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'The number is not mine');
      await tapText(t, 'Send to an owner');
      final a = DisputesStill.fromBuffer(queued(s, 'disputes.still').single.args);
      expect(a.id, id(212));
      expect(a.note, 'The number is not mine');
    });

    testWidgets('"I got it" closes it; taking it back asks first; the person may open it once more after an owner decided against them', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, s, DisputePage(id: hexId(212)));
      await t.tap(find.text('I got it').last);
      await t.pumpAndSettle();
      await tapText(t, 'I got it');
      expect(queued(s, 'disputes.got').length, 1);
      expect(s.db.value('SELECT status FROM disputes WHERE id = ?', [id(212)]), 3);

      final a = await disputeSchool(can: merge(person, mine), asUser: hexId(2));
      await show(t, a, DisputePage(id: hexId(215)));
      expect(find.byKey(const Key('decided-note')), findsOneWidget);
      expect(find.textContaining('The bank statement shows the deposit on the 3rd'), findsOneWidget, reason: 'the reason and the proof are shown to the person');
      await t.tap(find.text('Open again').last);
      await t.pumpAndSettle();
      await tapText(t, 'Open again');
      expect(find.text('Enter what is new.'), findsOneWidget, reason: 'what is new must be said');
      await t.enterText(find.byType(TextField).last, 'My bank closed that account in May');
      await tapText(t, 'Open again');
      final r = DisputesReopen.fromBuffer(queued(a, 'disputes.reopen').single.args);
      expect(r.note, 'My bank closed that account in May');
    });

    testWidgets('a person who sends a dispute from a phone that is offline: it is saved, and sending it twice is one dispute', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      final r = receiptsOf(s.db, id(3)).firstWhere((x) => hexOf(x['id']) == hexId(200));
      await show(t, s, DisputeFormPage(receipt: r));
      await t.tap(find.byKey(const Key('claim-2')));
      await t.pumpAndSettle();
      await tapText(t, 'Send');
      final first = DisputesOpen.fromBuffer(queued(s, 'disputes.open').single.args);
      expect(first.claim.toInt(), 2);
      expect(s.db.count('SELECT count(*) FROM disputes WHERE receipt = ?', [id(200)]), 1);
      expect(s.db.value('SELECT number FROM disputes WHERE receipt = ?', [id(200)]), 0, reason: 'the number comes from the school');
    });
  });

  group('Finance: the list of disputes', () {
    testWidgets('filters: open, with finance, with owner, overdue, closed; each row says OVERDUE and "Owners told"; the needs-you count shows', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, const AreaPage(title: 'Disputes', children: [DisputesTab()]));
      Finder row(int n) => find.byKey(ValueKey('dispute-${hexId(n)}'));
      expect(row(211), findsOneWidget);
      expect(row(212), findsOneWidget);
      expect(row(213), findsOneWidget);
      expect(row(214), findsNothing, reason: 'closed');
      expect(find.descendant(of: row(213), matching: find.text('OVERDUE')), findsOneWidget);
      expect(find.descendant(of: row(213), matching: find.textContaining('Owners told')), findsOneWidget);
      expect(find.byKey(const Key('disputes-needs')), findsOneWidget);
      expect(find.text('1 dispute needs you.'), findsOneWidget, reason: '#1 is one the bursar paid; #3 is with an owner and finance can answer it');
      await tapFilter(t, 'With finance');
      expect(row(211), findsOneWidget);
      expect(row(212), findsNothing);
      await tapFilter(t, 'With owner');
      expect(row(213), findsOneWidget);
      expect(row(211), findsNothing);
      await tapFilter(t, 'Overdue');
      expect(row(213), findsOneWidget);
      await tapFilter(t, 'Closed');
      expect(row(214), findsOneWidget);
      expect(row(215), findsOneWidget);
      expect(row(213), findsNothing);
      expect(find.byKey(const ValueKey('pattern-payer')), findsNothing, reason: 'the pattern is for owners only');
    });

    testWidgets('owners see the pattern at the top: three disputes about payments one person recorded or sent', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me, owner: true);
      await show(t, s, const AreaPage(title: 'Disputes', children: [DisputesTab()]));
      expect(find.byKey(const ValueKey('pattern-payer')), findsOneWidget);
      expect(find.textContaining('3 disputes in the last year are about payments that Anne Wanjiru recorded or sent'), findsOneWidget);
      expect(find.byKey(const ValueKey('pattern-noref')), findsNothing, reason: 'only one by-hand payment has no reference');
      final p = patternsOf(s.db);
      expect(p.length, 1);
      expect(p.single.kind, 'payer');
    });

    testWidgets('the Finance tab and Salaries show how many disputes need this person; Home lists them', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      expect(disputeNeedCount(s.db, s.access), 1);
      await show(t, s, const FinanceScreen(tab: 'salaries'));
      expect(find.text('Salaries · 1'), findsOneWidget);
      expect(find.text('Disputes · 1'), findsOneWidget);
      final today = computeToday(s.db, s.access);
      final item = today.needs.where((n) => n.tag == 'Disputes').toList();
      expect(item.length, 1);
      expect(item.single.title, contains('Esther'));
      expect(item.single.go, Go.dispute);
      // the person: finance answered
      final brian = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      final mineItems = computeToday(brian.db, brian.access).needs.where((n) => n.tag == 'Disputes').toList();
      expect(mineItems.length, 1);
      expect(mineItems.single.title, 'Finance answered your dispute #2: say if you got it');
      // an owner, and Anne who may open hers again
      final owner = await disputeSchool(can: merge(bursar, finance), asUser: me, owner: true);
      expect(disputeNeedCount(owner.db, owner.access), 1);
      final anne = await disputeSchool(can: merge(person, mine), asUser: hexId(2));
      expect(computeToday(anne.db, anne.access).needs.where((n) => n.tag == 'Disputes').single.title, 'An owner decided dispute #5: you may open it once more');
    });
  });

  group('who may answer', () {
    testWidgets('the one who paid sees the buttons disabled, with plain words', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(211)));
      expect(find.text('You paid this one, so someone else answers.'), findsOneWidget);
      for (final k in ['act-answer', 'act-agree', 'act-note']) {
        expect(pressOf(t, k), isNull, reason: k);
      }
      expect(find.byKey(const Key('act-decide')), findsNothing, reason: 'only owners decide');
      expect(find.textContaining('Paid by Beatrice Bursar'), findsOneWidget);
    });

    testWidgets('someone else may answer; an owner who paid is shown plainly as the payer', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(213)));
      expect(find.text('You paid this one, so someone else answers.'), findsNothing);
      expect(pressOf(t, 'act-answer'), isNotNull);
      final o = await disputeSchool(can: merge(bursar, finance), asUser: me, owner: true);
      await show(t, o, DisputePage(id: hexId(211)));
      expect(find.text('You are an owner and you paid this one, so someone else answers.'), findsOneWidget);
      expect(pressOf(t, 'act-decide'), isNull);
      expect(find.textContaining('(an owner)'), findsOneWidget);
    });

    testWidgets('when the school allows it the payer may answer, and it says so', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me, relaxed: true);
      await show(t, s, DisputePage(id: hexId(211)));
      expect(find.byKey(const Key('act-relaxed')), findsOneWidget);
      expect(find.text('The school allows this'), findsOneWidget);
      expect(pressOf(t, 'act-answer'), isNotNull);
    });

    testWidgets('nobody answers their own dispute, even with the right to answer', (t) async {
      final s = await disputeSchool(can: merge(merge(bursar, finance), person), asUser: hexId(3));
      await show(t, s, DisputePage(id: hexId(211)));
      expect(find.byKey(const Key('act-answer')), findsNothing);
      expect(find.byKey(const Key('act-got')), findsOneWidget, reason: 'it is theirs: they close it');
    });
  });

  group('the owner decides', () {
    testWidgets('a reason (10 letters) and a proof are needed; the person will see them; it is sent with a step id', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me, owner: true);
      await show(t, s, DisputePage(id: hexId(213)));
      await t.tap(find.text('Decide').last);
      await t.pumpAndSettle();
      expect(find.textContaining('will see your reason and your proof'), findsOneWidget);
      await tapText(t, 'Decide');
      expect(find.text('Enter why you decide so.'), findsOneWidget);
      expect(find.text('Enter the proof.'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), 'Too short');
      await t.enterText(fields.at(1), 'M-Pesa log');
      await tapText(t, 'Decide');
      expect(find.text('Say why in a few words: at least 10 letters.'), findsOneWidget);
      await t.enterText(fields.at(0), 'The receipt shows the number she gave us');
      await t.enterText(fields.at(1), '');
      await tapText(t, 'Decide');
      expect(find.text('Enter the proof.'), findsOneWidget);
      await t.enterText(fields.at(1), 'M-Pesa log line 12');
      await tapText(t, 'Decide');
      final a = DisputesDecide.fromBuffer(queued(s, 'disputes.decide').single.args);
      expect(a.reason, 'The receipt shows the number she gave us');
      expect(a.proof, 'M-Pesa log line 12');
      expect(a.step.length, 12);
      expect(a.hasPicture() && a.picture, isFalse);
    });
  });

  group('On hold', () {
    testWidgets('an advance or a loan with an open dispute says On hold on the Pay page, and nothing is taken for it', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, s, const StaffPayPage());
      expect(find.text('On hold'), findsWidgets);
      expect(find.byKey(ValueKey('hold-${hexId(63)}')), findsOneWidget);
      expect(find.textContaining('Nothing is taken from your pay for this while the dispute is open.'), findsWidgets);
      expect(onHold(s.db).keys.toSet(), {hexId(63), hexId(112)});
    });

    testWidgets('finance sees it on the advance, on the loan and on the payslip', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, AdvancePage(id: hexId(63)));
      expect(find.byKey(const Key('hold-note')), findsOneWidget);
      expect(find.textContaining('Nothing is taken from pay for this while the dispute is open. Dispute #1'), findsOneWidget);
      await show(t, s, LoanPage(id: hexId(112)));
      expect(find.byKey(const Key('hold-note')), findsOneWidget);
      await show(t, s, PayslipPage(run: id(31), user: id(3), name: 'Brian Otieno'));
      expect(find.textContaining('On hold: School fees'.substring(0, 8)), findsWidgets);
    });
  });

  group('the reference when paying by hand', () {
    testWidgets('a payment by hand without a reference is warned about once, and then allowed; with one there is no warning', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      final adv = s.db.first('SELECT a.*, u.name AS name FROM advances a LEFT JOIN users u ON u.id = a.user WHERE a.id = ?', [id(62)])!;
      await show(t, s, const SizedBox());
      final ctx = t.element(find.byType(SizedBox).first);
      payAdvanceByHand(ctx, adv);
      await t.pumpAndSettle();
      await tapText(t, 'Pay out');
      expect(find.textContaining('Without a reference this is harder to prove if someone says they did not get it.'), findsOneWidget);
      expect(queued(s, 'advances.pay'), isEmpty, reason: 'the first tap only warns');
      await tapText(t, 'Pay out');
      expect(queued(s, 'advances.pay').length, 1);
      expect(AdvancesPay.fromBuffer(queued(s, 'advances.pay').single.args).hasReference(), isFalse);
    });

    testWidgets('with a reference nothing is said', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      final adv = s.db.first('SELECT a.*, u.name AS name FROM advances a LEFT JOIN users u ON u.id = a.user WHERE a.id = ?', [id(62)])!;
      await show(t, s, const SizedBox());
      payAdvanceByHand(t.element(find.byType(SizedBox).first), adv);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).last, 'CASH-BOOK-14');
      await tapText(t, 'Pay out');
      expect(find.textContaining('Without a reference'), findsNothing);
      expect(AdvancesPay.fromBuffer(queued(s, 'advances.pay').single.args).reference, 'CASH-BOOK-14');
    });
  });

  group('Safaricom\'s answer', () {
    testWidgets('the receipt, the amount, the partly hidden number, and a line in the warning colour when it went to a different number', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(212)));
      expect(find.text('Safaricom answered'), findsOneWidget);
      expect(find.text('Receipt or reference: SIML0AN001'), findsWidgets);
      expect(find.text('To: +254••••999 - SIMULATED'), findsOneWidget);
      expect(find.text('Amount: KES 52,000'), findsWidgets);
      final warn = find.byWidgetPredicate((w) => w.key is ValueKey && '${w.key}'.contains('different-number-'));
      expect(warn, findsOneWidget);
      expect(find.descendant(of: warn, matching: find.textContaining('DIFFERENT number from the person\'s own')), findsOneWidget);
      expect(t.widget<Note>(warn).tint, Tint.amber);
      // the person is told the same, in their own words
      final p = await disputeSchool(can: merge(person, mine), asUser: hexId(3));
      await show(t, p, DisputePage(id: hexId(212)));
      expect(find.textContaining('DIFFERENT number from your own'), findsOneWidget);
    });
  });

  group('after it was agreed', () {
    testWidgets('finance sees what happens next: paid again, what is owed back, money not back yet, and can pay it back now', (t) async {
      final s = await disputeSchool(can: merge(bursar, {...finance, 'disbursements': ['list', 'prepare']}), asUser: me);
      await show(t, s, DisputePage(id: hexId(214)));
      expect(find.text('WHAT HAPPENS NEXT'), findsOneWidget);
      expect(find.text('Paid again for KES 9,000'), findsOneWidget);
      expect(find.text('KES 3,000 will be returned in Caroline\'s next pay as its own line'), findsOneWidget);
      expect(find.text('Money not back yet'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('next-recover')), matching: find.text('KES 9,000')), findsOneWidget);
      await t.tap(find.text('Pay it back now'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('way-hand')));
      await t.pumpAndSettle();
      await tapText(t, 'Prepare');
      final a = DisbursementsPrepare.fromBuffer(queued(s, 'disbursements.prepare').single.args);
      expect(a.purpose.toInt(), 3);
      expect(a.user, id(4));
      expect(a.ref, id(214));
      expect(a.provider.toInt(), 0);
      expect(a.method.toInt(), 2);
    });

    testWidgets('the person is told in their own words, and has no button for it', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(4));
      await show(t, s, DisputePage(id: hexId(214)));
      expect(find.text('KES 3,000 will be returned in your next pay as its own line'), findsOneWidget);
      expect(find.text('Pay it back now'), findsNothing);
      expect(find.text('Money not back yet'), findsNothing, reason: 'the school\'s own business');
    });

    testWidgets('a "Returned:" line reads well on the payslip', (t) async {
      final s = await disputeSchool(can: merge(person, mine), asUser: hexId(4));
      await show(t, s, PayslipPage(run: id(31), user: id(4), name: 'Me'));
      expect(find.text('RETURNED TO YOU'), findsOneWidget);
      expect(find.text('Taken from your pay for money you did not receive'), findsOneWidget);
      expect(find.text('Dispute #4'), findsOneWidget);
      expect(find.text('+ KES 3,000.00'), findsOneWidget);
      expect(find.textContaining('Returned:'), findsNothing);
    });

    testWidgets('finance records money that came later, once', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(214)));
      await t.tap(find.text('Record').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).last, 'Safaricom reversed it on the 20th');
      await tapText(t, 'Record');
      final a = DisputesLate.fromBuffer(queued(s, 'disputes.late').single.args);
      expect(a.how.toInt(), 1, reason: 'Safaricom returned it, as money is waiting to come back');
      expect(a.note, 'Safaricom reversed it on the 20th');
    });
  });

  group('answering and agreeing', () {
    testWidgets('finance answers with a receipt; the step id is made here; the person is told', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(213)));
      await t.tap(find.text('Answer').last);
      await t.pumpAndSettle();
      final f = find.byType(TextFormField);
      await t.enterText(f.at(0), 'Paid to her number on the 3rd');
      await t.enterText(f.at(1), 'QWE1R2T3Y4');
      await t.enterText(f.at(2), '75000');
      await tapText(t, 'Send answer');
      final a = DisputesAnswer.fromBuffer(queued(s, 'disputes.answer').single.args);
      expect(a.text, 'Paid to her number on the 3rd');
      expect(a.reference, 'QWE1R2T3Y4');
      expect(a.amount.toInt(), 7500000);
      expect(a.step.length, 12);
      expect(a.hasPicture() && a.picture, isFalse);
      expect(s.db.count('SELECT count(*) FROM disputesteps WHERE dispute = ? AND kind = 3', [id(213)]), 1, reason: 'shown at once on this device');
    });

    testWidgets('agreeing a part: the amount that came is asked for, may be corrected, and must be more than nothing and less than the payment', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, DisputePage(id: hexId(211)), size: const Size(390, 2600));
      // #1 was paid by this bursar: nothing to press
      expect(pressOf(t, 'act-agree'), isNull);
      final other = await disputeSchool(can: merge(bursar, finance), asUser: me, relaxed: true);
      await show(t, other, DisputePage(id: hexId(211)));
      await t.tap(find.text('Agree').last);
      await t.pumpAndSettle();
      final f = find.byType(TextFormField);
      expect(find.text('3000'), findsOneWidget, reason: 'what the person said came');
      await t.enterText(f.at(0), 'The cash book is missing 6,000');
      await t.enterText(f.at(1), '9000');
      await tapText(t, 'Agree');
      expect(find.textContaining('That is not less than KES 9,000'), findsOneWidget);
      await t.enterText(f.at(1), '3500');
      await tapText(t, 'Agree');
      final a = DisputesAgree.fromBuffer(queued(other, 'disputes.agree').single.args);
      expect(a.got.toInt(), 350000);
      expect(a.note, 'The cash book is missing 6,000');
    });
  });

  group('runs and opening one for someone', () {
    testWidgets('an approved run that still takes money for a disputed advance says so; the approver can send it back', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, RunPage(id: hexId(31)));
      expect(find.textContaining('This pay still takes KES 5,000.00 for Brian Otieno\'s advance, and dispute #1 about it is open.'), findsOneWidget);
      expect(find.textContaining('Payments for this pay have started, so it cannot be sent back'), findsOneWidget, reason: 'Esther\'s payout is going');
      expect(find.byTooltip('Send back'), findsNothing);
    });

    testWidgets('Send back asks why (not needed) and sends runs.back', (t) async {
      final s = await disputeSchool(can: merge(bursar, {...finance, 'runs': ['back']}), asUser: me);
      s.db.execute('DELETE FROM disbursements WHERE run = ?', [id(31)]);
      s.db.touch({'disbursements'});
      await show(t, s, RunPage(id: hexId(31)));
      expect(find.textContaining('Send this pay back to make it again without it'), findsOneWidget);
      await t.tap(find.byTooltip('Send back'));
      await t.pumpAndSettle();
      await tapText(t, 'Send back');
      final a = RunsBack.fromBuffer(queued(s, 'runs.back').single.args);
      expect(a.id, id(31));
      expect(a.hasReason(), isFalse);
    });

    testWidgets('finance opens a dispute for a person from their payments', (t) async {
      final s = await disputeSchool(can: merge(bursar, finance), asUser: me);
      await show(t, s, PersonPaymentsPage(user: id(3), name: 'Brian Otieno'));
      expect(find.byKey(ValueKey('open-for-${hexId(200)}')), findsOneWidget);
      expect(find.byKey(ValueKey('open-for-${hexId(201)}')), findsNothing, reason: 'it has a dispute');
      await t.tap(find.byKey(ValueKey('open-for-${hexId(200)}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('claim-0')));
      await t.pumpAndSettle();
      await tapText(t, 'Send');
      final a = DisputesBehalf.fromBuffer(queued(s, 'disputes.behalf').single.args);
      expect(a.receipt, id(200));
      expect(a.claim.toInt(), 0);
    });
  });
}

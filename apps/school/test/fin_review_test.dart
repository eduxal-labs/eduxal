// Faults found when Finance was reviewed: a reversed supplier invoice is not paid, an order is agreed to at the price of the chosen quotation, a month is
// closed without a connection, the head of a department reads the department's budget, and a line on what students owe always names the student.
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' show ApiError, ExTextField;
import 'package:eduxal_school/screens/fin_accounts.dart';
import 'package:eduxal_school/screens/fin_buy.dart';
import 'package:eduxal_school/screens/fin_kit.dart';
import 'package:eduxal_school/screens/fin_periods.dart';
import 'package:eduxal_school/screens/fin_spend.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/grants.dart';
import 'support/harness.dart';

const _day = 86400000;

void main() {
  final now = DateTime.now().millisecondsSinceEpoch;
  final hex = [for (var i = 0; i < 100; i++) i.toRadixString(16).padLeft(24, '0')];
  tearDown(() => Books.fake = null);

  void supplier(SchoolCtx s) => insertRow(s.db, 'suppliers', {'id': idOf(10), 'name': 'Glass Works', 'closed': 0, 'created': now, 'updated': now});

  testWidgets('a reversed supplier invoice says so, owes nothing and offers no payment', (t) async {
    final s = await memorySchool(test: false);
    supplier(s);
    insertRow(s.db, 'sinvoices', {'id': idOf(20), 'number': 1, 'supplier': idOf(10), 'ref': 'GW-1', 'day': now, 'total': 180000, 'status': 1, 'staff': idOf(3), 'created': now, 'paid': 0});
    await pumpPage(t, s, SupplierInvoicePage(id: hex[20]));
    expect(find.text('Record a payment'), findsOneWidget);
    insertRow(s.db, 'sinvoices', {'id': idOf(21), 'number': 2, 'supplier': idOf(10), 'ref': 'GW-1', 'day': now, 'total': 180000, 'status': 1, 'staff': idOf(3), 'created': now, 'paid': 0, 'reverses': idOf(20)});
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, SupplierInvoicePage(id: hex[20]));
    expect(find.text('Record a payment'), findsNothing);
    expect(find.text('Reverse the invoice'), findsNothing);
    expect(find.textContaining('nothing is owed for it'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const SingleChildScrollView(child: InvoicesTab()));
    expect(find.textContaining('Reversed'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('an order is agreed to at the prices of the chosen quotation, and its files are listed', (t) async {
    final s = await memorySchool(test: false);
    supplier(s);
    insertRow(s.db, 'purchases', {'id': idOf(30), 'number': 4, 'title': 'Stands', 'status': 2, 'requester': idOf(3), 'approver': idOf(4), 'total': 100000, 'created': now, 'updated': now});
    insertRow(s.db, 'needs', {'id': idOf(31), 'purchase': idOf(30), 'name': 'Stand', 'quantity': 2000, 'unit': 'piece', 'price': 50000, 'position': 1});
    insertRow(s.db, 'quotes', {'id': idOf(32), 'purchase': idOf(30), 'supplier': idOf(10), 'status': 2, 'reason': 'Only one', 'staff': idOf(3), 'created': now, 'files': jsonEncode([{'id': hex[33], 'type': 'application/pdf', 'size': 9, 'time': now, 'name': 'prices.pdf'}])});
    insertRow(s.db, 'quote_lines', {'quote': idOf(32), 'need': idOf(31), 'price': 65000});
    await pumpPage(t, s, QuotesPage(purchase: hex[30]));
    expect(find.textContaining('1 file'), findsOneWidget);
    await t.ensureVisible(find.textContaining('1 file'));
    await t.tap(find.textContaining('1 file'));
    await t.pumpAndSettle();
    expect(find.text('prices.pdf'), findsOneWidget);
    expect(find.byTooltip('Add a file'), findsNothing, reason: 'a chosen quotation keeps its papers as they are');
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await t.tap(find.text('Order').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Order').last);
    await t.pumpAndSettle();
    expect(find.textContaining('1,300'), findsWidgets, reason: 'two at 650, not two at 500');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a month is closed without a connection, and the question says nothing could be checked', (t) async {
    final s = await memorySchool(test: false, online: false);
    Books.fake = (school, what, q) async => throw ApiError(0, 'offline', 'No connection.');
    await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => closeWithChecklist(c), child: const Text('go'))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.text('Close').last);
    await t.pumpAndSettle();
    expect(find.textContaining('could not be checked'), findsOneWidget);
    await t.tap(find.text('Close').last);
    await t.pumpAndSettle();
    expect(s.db.select('SELECT * FROM closings'), hasLength(1), reason: 'closed here first, and sent when there is a connection');
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the head of a department reads the budget with the names of its accounts, and changes nothing', (t) async {
    final base = await memorySchool(test: false);
    insertRow(base.db, 'budgets', {'id': idOf(50), 'name': 'Science budget', 'kind': 0, 'year': 2026, 'status': 2, 'staff': idOf(3), 'created': now, 'updated': now});
    insertRow(base.db, 'budget_lines', {'id': idOf(51), 'budget': idOf(50), 'account': idOf(52), 'amount': 300000, 'position': 0});
    Books.fake = (school, what, q) async => what == 'budget' ? {'lines': [{'account': hex[52], 'code': '5020', 'name': 'Laboratory', 'type': 4, 'planned': 300000, 'promised': 0, 'spent': 120000, 'left': 180000}]} : throw ApiError(403, 'forbidden', 'no');
    final s = holding(base, [('budgets', 'list', null), ('budgets', 'view', null), ('budget_lines', 'list', null)]);
    await pumpPage(t, s, BudgetPage(id: hex[50]), size: const Size(320, 640), text: 2);
    expect(find.textContaining('Laboratory'), findsWidgets);
    expect(find.textContaining('No lines yet'), findsNothing);
    expect(find.text('Amend a figure'), findsNothing);
    await t.ensureVisible(find.textContaining('Laboratory').first);
    await t.tap(find.textContaining('Laboratory').first, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.textContaining('Amend'), findsNothing, reason: 'a line opens nothing they may not do');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('opening balances: what a student owes is not sent without the student', (t) async {
    final s = await memorySchool(test: false);
    insertRow(s.db, 'accounts', {'id': idOf(60), 'code': '1200', 'name': 'Fees owed by students', 'type': 0, 'tag': 'receivable', 'closed': 0, 'builtin': 1, 'created': now - _day});
    await pumpPage(t, s, const JournalEditor(opening: true), size: const Size(390, 1400));
    await t.tap(find.text('Account 1'), warnIfMissed: false);
    await t.pumpAndSettle();
    await t.tap(find.text('1200 Fees owed by students').last);
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(ExTextField, 'Debit').first, '5000');
    await t.pumpAndSettle();
    expect(find.textContaining('Choose the student or the supplier'), findsOneWidget);
    await t.tap(find.text('Enter the opening balances'), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.text('Enter the opening balances?'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}

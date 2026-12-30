// Every place of Finance, and every tab inside it: with nothing in the school, with a full school (many rows, long names), and with very large
// amounts, on a phone (320 and 390 wide), a tablet and a desktop (1024 and 1280), and at text size 2. Nothing may throw or overflow.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/fin_kit.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

const _day = 86400000;
const _places = ['dashboard', 'fees', 'payments', 'receipts', 'expenditure', 'budgets', 'accounting', 'bank', 'payroll', 'scholarships', 'procurement', 'reports', 'periods', 'settings', 'pay', 'requests'];
const _sizes = [(Size(320, 640), 1.0), (Size(390, 844), 1.0), (Size(1024, 768), 1.0), (Size(1280, 800), 1.0), (Size(320, 640), 2.0)];
const _huge = 99999999999999; // 999,999,999,999.99

/// What the school's server would answer for the pages that read the books, with amounts as big as the money can hold.
Map<String, Object?> _answer(String what, Map<String, String> q, {required bool big, required bool full}) {
  final n = big ? _huge : 125050;
  final rows = full ? [for (var i = 0; i < 40; i++) {'id': idOf(100 + i), 'party': idOf(40 + i % 3), 'name': 'A very long name of an account or a person number $i that goes on and on', 'code': '${1000 + i}', 'type': i % 5, 'debit': n, 'credit': 0, 'number': i + 1, 'day': DateTime.now().millisecondsSinceEpoch - i * _day, 'memo': 'A long memo that explains what this entry was for, at some length', 'total': n, 'b0': n, 'b31': n, 'b61': n, 'b90': n, 'balance': n, 'credit_': n, 'status': 1, 'kind': 0, 'source': 'payment'}] : <Map<String, Object?>>[];
  return {
    'rows': rows, 'journals': rows, 'lines': rows, 'items': <Object?>[], 'open': <Object?>[], 'accounts': rows, 'months': <Object?>[],
    'debit': full ? n : 0, 'credit': full ? n : 0, 'balanced': true, 'difference': 0, 'closing': full ? n : 0, 'opening': 0, 'total': full ? n : 0,
    'fees': {'billed': full ? n : 0, 'waived': 0, 'expected': full ? n : 0, 'collected': full ? n : 0, 'outstanding': full ? n : 0, 'credit': 0},
    'spent': full ? n : 0, 'cash': {'total': full ? n : 0, 'accounts': <Object?>[]}, 'overdue': {'count': 0, 'amount': 0}, 'waiting': <String, Object?>{}, 'nearly': <Object?>[],
    'ready': true, 'done': true, 'counters': <Object?>[], 'lines_': rows, 'assets': rows, 'liabilities': rows, 'equity': rows, 'income': rows, 'expense': rows,
    'totalAssets': n, 'totalLiabilities': n, 'totalEquity': 0, 'totalEquityAndResult': 0, 'totalIncome': n, 'totalExpense': n, 'result': 0, 'next': null,
  };
}

void main() {
  for (final (mode, big, full) in [('empty', false, false), ('full', false, true), ('very large amounts', true, true)]) {
    for (final (size, text) in _sizes) {
      testWidgets('every place of Finance, $mode, ${size.width.toInt()} wide, text ${text.toInt()}', (t) async {
        Books.fake = (school, what, q) async => _answer(what, q, big: big, full: full);
        addTearDown(() => Books.fake = null);
        final s = await memorySchool(test: false);
        final now = DateTime.now().millisecondsSinceEpoch;
        if (full) {
          insertRow(s.db, 'terms', {'id': idOf(30), 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * _day, 'ends': now + 60 * _day});
          for (var i = 0; i < 30; i++) {
            insertRow(s.db, 'students', {'id': idOf(40 + i), 'name': 'Student with a rather long name number $i', 'number': 1 + i, 'gender': i % 2, 'status': 0, 'created': now, 'updated': now});
            insertRow(s.db, 'payments', {'id': idOf(100 + i), 'student': idOf(40 + i), 'amount': big ? _huge : 1000 * (i + 1), 'method': i % 6, 'reference': 'REF$i', 'paid': now - i * _day, 'status': i % 7 == 0 ? 2 : 1, 'created': now, 'receipt': i + 1});
            insertRow(s.db, 'expenses', {'id': idOf(150 + i), 'category': idOf(200), 'day': now - i * _day, 'amount': big ? _huge : 500 * (i + 1), 'payee': 'Payee with a long name $i', 'method': 0, 'created': now, 'voucher': i + 1});
          }
          insertRow(s.db, 'categories', {'id': idOf(200), 'name': 'Food and other things the kitchen buys', 'builtin': 1, 'created': now});
        }
        for (final place in _places) {
          await pumpPage(t, s, FinanceScreen(tab: place), size: size, text: text);
          expect(t.takeException(), isNull, reason: '$place at ${size.width} text $text');
          for (final subs in find.byType(Subs).evaluate().toList()) {
            final items = (subs.widget as Subs).items;
            for (final item in items.skip(1)) {
              final f = find.descendant(of: find.byWidget(subs.widget), matching: find.text(item.$2));
              if (f.evaluate().isEmpty) continue;
              await t.ensureVisible(f.first);
              await t.tap(f.first, warnIfMissed: false);
              await t.pumpAndSettle();
              expect(t.takeException(), isNull, reason: '$place / ${item.$1} at ${size.width} text $text');
            }
          }
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}

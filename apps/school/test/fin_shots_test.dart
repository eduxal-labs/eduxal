// Pictures of the places of Finance on a phone and a wide screen, for looking at (SHOTS=<folder> flutter test test/fin_shots_test.dart).
// Without SHOTS it only checks that each place draws without a fault. The pictures are never committed.
import 'package:eduxal_school/screens/fin_kit.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const _day = 86400000;

Map<String, Object?> _row(int i, {String? name, int? n}) => {
  'id': idOf(100 + i), 'party': idOf(40 + i % 3), 'name': name ?? 'Account $i', 'code': '${1000 + i * 10}', 'type': i % 5, 'debit': n ?? 1250000 * (i + 1), 'credit': 0, 'number': i + 1,
  'day': DateTime.now().millisecondsSinceEpoch - i * _day, 'memo': 'Fees from Term 1', 'total': n ?? 1250000 * (i + 1), 'b0': 800000, 'b31': 300000, 'b61': 100000, 'b90': 50000, 'balance': 1250000 * (i + 1), 'status': 1, 'kind': 0, 'source': 'payment',
};

Map<String, Object?> _answer(String what, Map<String, String> q) {
  final now = DateTime.now();
  final rows = [for (var i = 0; i < 8; i++) _row(i, name: const ['Cash on hand', 'Bank', 'M-Pesa', 'Fees owed by students', 'Tuition fees', 'Salaries', 'Food', 'Repairs'][i])];
  return {
    'rows': rows, 'journals': rows, 'lines': rows, 'accounts': rows, 'items': <Object?>[], 'open': <Object?>[], 'counters': <Object?>[],
    'debit': 22_500_000, 'credit': 22_500_000, 'balanced': true, 'difference': 0, 'closing': 5_400_000, 'opening': 1_000_000, 'total': 22_500_000, 'next': null,
    'fees': {'billed': 48_000_000, 'waived': 1_200_000, 'expected': 46_800_000, 'collected': 31_250_000, 'outstanding': 15_550_000, 'credit': 500_000},
    'spent': 12_480_000,
    'cash': {'total': 9_140_000, 'accounts': [{'id': idOf(1), 'name': 'Cash', 'kind': 0, 'balance': 640_000, 'closed': false}, {'id': idOf(2), 'name': 'Bank', 'kind': 1, 'balance': 6_900_000, 'closed': false}, {'id': idOf(3), 'name': 'M-Pesa', 'kind': 2, 'balance': 1_600_000, 'closed': false}]},
    'months': [for (var m = 5; m >= 0; m--) {'month': DateTime(now.year, now.month - m).year * 100 + DateTime(now.year, now.month - m).month, 'income': 4_000_000 + (m * 650_000), 'expense': 1_800_000 + (m % 3) * 400_000}],
    'overdue': {'count': 23, 'amount': 6_320_000}, 'waiting': {'asks': 2, 'refunds': 1, 'purchases': 3, 'journals': 1, 'invoices': 2, 'payments': 4, 'unmatched': 3, 'budgets': 0, 'awards': 2, 'runs': 1},
    'nearly': [{'budget': idOf(9), 'name': 'Budget ${now.year}', 'account': idOf(8), 'accountName': 'Food', 'planned': 2_000_000, 'used': 1_700_000, 'percent': 85}],
    'assets': rows.take(4).toList(), 'liabilities': rows.skip(4).take(2).toList(), 'equity': rows.skip(6).take(1).toList(), 'income': rows.take(3).toList(), 'expense': rows.skip(5).take(3).toList(),
    'totalAssets': 22_500_000, 'totalLiabilities': 7_000_000, 'totalEquity': 14_000_000, 'totalEquityAndResult': 15_500_000, 'totalIncome': 31_250_000, 'totalExpense': 12_480_000, 'result': 18_770_000,
  };
}

void main() {
  const places = ['dashboard', 'fees', 'payments', 'receipts', 'expenditure', 'budgets', 'accounting', 'bank', 'payroll', 'scholarships', 'procurement', 'reports', 'periods', 'settings'];
  for (final (label, size) in [('phone', const Size(390, 844)), ('phone320', const Size(320, 640)), ('wide', const Size(1280, 800))]) {
    shellTest('Finance, every place ($label)', (t) async {
      Books.fake = (school, what, q) async => _answer(what, q);
      addTearDown(() => Books.fake = null);
      final w = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);
      await pumpShell(t, schoolOf(w, full: true).id, size: size);
      for (final key in places) {
        School.of(t.element(find.byType(Scaffold).first)).openSection('finance.$key');
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(t.takeException(), isNull, reason: key);
        await snap(t, 'fin-$key-$label');
      }
    });
  }
}

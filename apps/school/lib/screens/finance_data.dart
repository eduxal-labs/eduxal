// Finance: who sees the tab, the words for each step, and the numbers of the Overview. The numbers come from the
// school's own totals (the `tallies` rows): the app adds nothing up, so every screen shows the same figures.

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import 'children_data.dart' show currentTerm;

/// All categories, all departments: the "all" in a total.
final zeroId = List<int>.filled(12, 0);

/// Finance is a main tab for people who run money: fees, expenses, the totals, salaries, or the purchases flow.
/// Ordinary staff who only ask for things do not get it.
bool hasFinance(Access a) =>
    a.officeAreas.any((x) => x.key == 'fees') ||
    a.anywhere('expenses', 'list') ||
    a.anywhere('tallies', 'view') ||
    a.anywhere('ledger', 'dashboard') ||
    a.anywhere('ledger', 'view') ||
    a.anywhere('ledger', 'reports') ||
    a.anywhere('runs', 'list') ||
    a.anywhere('purchases', 'approve') ||
    a.anywhere('purchases', 'release') ||
    a.anywhere('deliveries', 'receive');

/// Purchase steps in plain words (purchases.status).
const purchaseSteps = ['Draft', 'Requested', 'Approved', 'Rejected', 'Paid out', 'Part received', 'Received', 'Closed'];
String purchaseStep(Object? status) => status is int && status >= 0 && status < purchaseSteps.length ? purchaseSteps[status] : '';

const runSteps = ['Draft', 'Approved', 'Paid'];
String runStep(Object? status) => status is int && status >= 0 && status < runSteps.length ? runSteps[status] : '';

const payMethods = [(0, 'Cash'), (1, 'M-Pesa'), (2, 'Bank'), (3, 'Cheque'), (4, 'Card'), (5, 'Other')];
String payMethod(Object? m) => payMethods.firstWhere((x) => x.$1 == m, orElse: () => (5, 'Other')).$2;

/// One period's money, as the school worked it out.
class Money {
  const Money({this.inn = 0, this.out = 0});
  final int inn;
  final int out;
  int get balance => inn - out;
}

class FinanceNumbers {
  FinanceNumbers(this.db) {
    final now = DateTime.now();
    year = 'y:${now.year}';
    final t = currentTerm(db);
    term = t == null ? null : 't:${t.id}';
    termName = t?.name;
  }
  final Db db;
  late final String year;
  late final String? term;
  late final String? termName;

  int _sum(int kind, String period, [Object? category]) =>
      (db.value('SELECT amount FROM tallies WHERE kind = ? AND period = ? AND category = ? AND department = ?', [kind, period, category ?? zeroId, zeroId]) as int?) ?? 0;
  Money period(String? key) => key == null ? const Money() : Money(inn: _sum(1, key), out: _sum(0, key));
  late final thisYear = period(year);
  late final thisTerm = period(term);
  late final overdue = (count: (db.value("SELECT count FROM tallies WHERE kind = 2 AND period = 'now'") as int?) ?? 0, amount: _sum(2, 'now'));
  int pending(String which) => (db.value('SELECT count FROM tallies WHERE kind = 3 AND period = ?', [which]) as int?) ?? 0;
  late final requested = pending('requested');
  late final approved = pending('approved');
  late final goods = pending('goods');
  late final runs = pending('runs');

  /// What was spent by category in a period, biggest first (the school's totals, never added here).
  List<({String name, int amount})> byCategory(String? key) => key == null
      ? const []
      : [
          for (final r in db.select(
            'SELECT c.name AS name, t.amount AS amount FROM tallies t JOIN categories c ON c.id = t.category WHERE t.kind = 0 AND t.period = ? AND t.department = ? ORDER BY t.amount DESC',
            [key, zeroId],
          ))
            (name: r['name'] as String, amount: r['amount'] as int),
        ];
}

/// The choice when a fee structure is made: for one term, or for a whole school year (billed once in it).
class StructureWhere {
  const StructureWhere(this.whole, this.term, this.year);
  final bool whole;
  final List<int>? term;
  final int? year;
}

/// The options of the "For" field: each term that exists, then each year that has terms as "Whole year".
List<(String, String)> structureWhereOptions(Db db) => [
  for (final t in db.select('SELECT id, name FROM terms ORDER BY starts DESC')) ('t:${hexOf(t['id'])}', t['name'] as String),
  for (final y in db.select('SELECT DISTINCT year FROM terms ORDER BY year DESC')) ('y:${y['year']}', 'Whole year ${y['year']}'),
];

StructureWhere? parseStructureWhere(String? v) {
  if (v == null) return null;
  if (v.startsWith('t:')) return StructureWhere(false, bytesOf(v.substring(2)), null);
  if (v.startsWith('y:')) return StructureWhere(true, null, int.tryParse(v.substring(2)));
  return null;
}

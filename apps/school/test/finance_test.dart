import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/finance_data.dart';

void main() {
  late Db db;
  final now = DateTime.now().millisecondsSinceEpoch;
  Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
  void term(int n, int year, int number) => db.execute('INSERT INTO terms (id, year, number, name, starts, ends, created) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [id(n), year, number, 'Term $number $year', now - 30 * 86400000, now + 30 * 86400000, now]);
  void tally(int kind, String period, int amount, {int count = 1, List<int>? category}) =>
      db.execute('INSERT INTO tallies (kind, period, category, department, count, amount, updated) VALUES (?, ?, ?, ?, ?, ?, ?)', [kind, period, category ?? zeroId, zeroId, count, amount, now]);

  setUp(() {
    final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    db = Db.memory();
    Schema.from(raw).apply(db);
  });
  tearDown(() => db.close());

  test('the contract has the finance tables and the term or year action', () {
    for (final t in ['expenses', 'purchases', 'needs', 'deliveries', 'pay', 'adjusts', 'runs', 'payslips', 'closings', 'tallies', 'categories']) {
      expect(db.select('PRAGMA table_info("$t")'), isNotEmpty, reason: t);
    }
    expect(db.select('PRAGMA table_info("structures")').map((c) => c['name']), containsAll(['year', 'whole', 'needs']));
  });

  test('steps and methods read in plain words', () {
    expect(purchaseStep(0), 'Draft');
    expect(purchaseStep(3), 'Rejected');
    expect(purchaseStep(7), 'Closed');
    expect(purchaseStep(99), '');
    expect(runStep(2), 'Paid');
    expect(payMethod(1), 'M-Pesa');
  });

  test('a fee structure asks for a term that exists or a whole year', () {
    expect(structureWhereOptions(db), isEmpty);
    term(1, 2027, 1);
    term(2, 2027, 2);
    final options = structureWhereOptions(db);
    expect(options.where((o) => o.$1.startsWith('t:')).length, 2);
    expect(options.where((o) => o.$1 == 'y:2027').single.$2, 'Whole year 2027');
    final one = parseStructureWhere('t:${hexOf(id(1))}')!;
    expect(one.whole, isFalse);
    expect(one.term, id(1));
    final year = parseStructureWhere('y:2027')!;
    expect(year.whole, isTrue);
    expect(year.year, 2027);
    expect(parseStructureWhere(null), isNull);
    expect(parseStructureWhere('x:1'), isNull);
  });

  test('the overview reads the school\'s totals and adds nothing up', () {
    term(1, DateTime.now().year, 1);
    tally(1, 'y:${DateTime.now().year}', 900000);
    tally(0, 'y:${DateTime.now().year}', 250000);
    tally(2, 'now', 40000, count: 3);
    tally(3, 'requested', 0, count: 2);
    final n = FinanceNumbers(db);
    expect(n.thisYear.inn, 900000);
    expect(n.thisYear.out, 250000);
    expect(n.thisYear.balance, 650000);
    expect(n.overdue.count, 3);
    expect(n.overdue.amount, 40000);
    expect(n.requested, 2);
    expect(n.approved, 0);
    expect(n.termName, isNotNull);
  });

  testWidgets('the overview shows money in, out and balance, and what waits; phone and desktop', (t) async {
    term(1, DateTime.now().year, 1);
    tally(1, 'y:${DateTime.now().year}', 900000);
    tally(0, 'y:${DateTime.now().year}', 250000);
    tally(2, 'now', 40000, count: 3);
    final n = FinanceNumbers(db);
    for (final size in [const Size(400, 800), const Size(1400, 900)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FinanceOverview(n: n, cash: (c) => 'KES ${(c ?? 0) ~/ 100}')))));
      expect(find.text('Money in'), findsWidgets);
      expect(find.text('Balance'), findsWidgets);
      expect(find.text('KES 6500'), findsOneWidget);
      expect(find.text('Overdue fees'), findsOneWidget);
    }
    addTearDown(t.view.reset);
  });
}

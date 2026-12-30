// The papers of Finance: money in words, receipts on A4, A5 and a till roll (one page each, the words that matter, Copy and Reversed across them),
// vouchers, orders, tables and statements; and the bank files the school reads (dates, amounts and columns as banks write them, files with
// odd lines in them). PDFs are opened with pdftotext, so the words are the ones a person would read.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_school/data/table_file.dart';
import 'package:eduxal_school/screens/fin_import.dart';
import 'package:eduxal_school/screens/fin_pdf.dart';
import 'package:eduxal_school/screens/payslip_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

String cash(int? c) => 'KES ${((c ?? 0) / 100).toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+\.)'), (m) => '${m[1]},')}';
const head = Letterhead('Sunrise Academy', contact: 'Box 1, Nairobi · 0700 000 000');

Future<({String text, int pages})> read(Uint8List bytes, String name) async {
  expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  final dir = Directory.systemTemp.createTempSync('fin_pdf_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final f = File('${dir.path}/$name.pdf')..writeAsBytesSync(bytes);
  final keep = Platform.environment['PDFS']; // for looking at (never committed)
  if (keep != null) {
    Directory(keep).createSync(recursive: true);
    File('$keep/$name.pdf').writeAsBytesSync(bytes);
  }
  final r = Process.runSync('pdftotext', ['-layout', f.path, '-']);
  final text = r.stdout as String;
  return (text: text, pages: '\f'.allMatches(text).length);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('money in words', () {
    test('whole numbers', () {
      expect(numberInWords(0), 'zero');
      expect(numberInWords(7), 'seven');
      expect(numberInWords(13), 'thirteen');
      expect(numberInWords(20), 'twenty');
      expect(numberInWords(21), 'twenty-one');
      expect(numberInWords(100), 'one hundred');
      expect(numberInWords(101), 'one hundred and one');
      expect(numberInWords(1000), 'one thousand');
      expect(numberInWords(12345), 'twelve thousand three hundred and forty-five');
      expect(numberInWords(1000000), 'one million');
      expect(numberInWords(2500000), 'two million five hundred thousand');
    });
    test('amounts with cents and the biggest the money holds', () {
      expect(amountInWords(125050, 'KES').toLowerCase(), contains('one thousand two hundred and fifty'));
      expect(amountInWords(125050, 'KES').toLowerCase(), contains('fifty cents'));
      expect(amountInWords(100, 'KES').toLowerCase(), contains('one'));
      expect(amountInWords(99999999999999, 'KES').toLowerCase(), contains('billion'));
      expect(amountInWords(0, 'KES').toLowerCase(), contains('zero'));
    });
  });

  group('receipts', () {
    for (final size in ReceiptSize.values) {
      test('${size.name}: one page, with who paid, how much and the number', () async {
        final bytes = await receiptPdf(head: head, size: size, number: 'R-00042', student: 'Amina Wanjiru', admission: '1042', className: 'Grade 7 Blue', amount: 1250050, currency: 'KES', cash: cash, method: 'M-Pesa', reference: 'QWE123RTY', payer: 'Mary Wanjiru', paid: DateTime.utc(2027, 3, 14).millisecondsSinceEpoch, receivedBy: 'Brian Bursar', balanceAfter: 500000);
        final r = await read(bytes, 'receipt_${size.name}');
        expect(r.pages, 1, reason: 'a receipt is one page');
        for (final w in ['Sunrise Academy', 'R-00042', 'Amina Wanjiru', '12,500.50', 'M-Pesa', 'QWE123RTY', 'Mary Wanjiru', 'Brian Bursar', '14 Mar 2027']) {
          expect(r.text, contains(w), reason: '${size.name}: $w');
        }
        expect(r.text.toLowerCase(), contains('twelve thousand five hundred'), reason: 'the amount in words');
        expect(r.text, isNot(contains('COPY')));
        expect(r.text, isNot(contains('REVERSED')));
      });
    }
    test('a copy says so, a reversed one says so with why, a waiting one says it is waiting', () async {
      final base = (bool copy, bool reversed, bool pending) => receiptPdf(head: head, size: ReceiptSize.a5, number: 'R-9', student: 'Brian Otieno', amount: 100000, currency: 'KES', cash: cash, method: 'Cash', paid: DateTime.utc(2027, 1, 5).millisecondsSinceEpoch, copy: copy, reversed: reversed, reversedWhy: 'Cheque bounced', pending: pending);
      expect((await read(await base(true, false, false), 'copy')).text.toUpperCase(), contains('COPY'));
      final rev = (await read(await base(false, true, false), 'rev')).text;
      expect(rev.toUpperCase(), contains('REVERSED'));
      expect(rev, contains('Cheque bounced'));
      expect((await read(await base(false, false, true), 'pend')).text.toLowerCase(), contains('not confirmed'));
    });
    test('a very long name and a very large amount still fit on one page, and odd characters are cleaned', () async {
      final bytes = await receiptPdf(head: const Letterhead('A school with a rather long name that goes on and on and on'), size: ReceiptSize.roll, number: 'R-1', student: 'Wanjiru “Wambui” Kamau–Njoroge ${'Longname ' * 12}', amount: 99999999999999, currency: 'KES', cash: cash, method: 'Bank deposit', reference: 'X' * 40, paid: 0);
      final r = await read(bytes, 'long');
      expect(r.pages, 1);
      expect(r.text, contains('999,999,999,999.99'));
    });
  });

  group('vouchers, orders, tables and statements', () {
    test('a payment voucher has the payee, the category, the amount in words and who prepared and approved it', () async {
      final r = await read(await voucherPdf(head: head, number: 'V-0007', day: DateTime.utc(2027, 2, 2).millisecondsSinceEpoch, payee: 'Mama Mboga', category: 'Food', amount: 450000, currency: 'KES', cash: cash, method: 'Cash', note: 'Vegetables for the week', preparedBy: 'Clara Clerk', approvedBy: 'Harry Head'), 'voucher');
      expect(r.pages, 1);
      for (final w in ['V-0007', 'Mama Mboga', 'Food', '4,500.00', 'Vegetables for the week', 'Clara Clerk', 'Harry Head']) {
        expect(r.text, contains(w), reason: w);
      }
      expect(r.text.toLowerCase(), contains('four thousand five hundred'));
    });
    test('an order says what is bought, from whom, and the total; a cancelled one says so', () async {
      Future<String> order(bool cancelled) async => (await read(await orderPdf(head: head, number: 'O-12', day: 0, supplier: 'Kasuku Stationers', title: 'Stationery', lines: const [['Paper', '10 ream', '1,000.00', '10,000.00'], ['Pens', '5 box', '2,000.00', '10,000.00']], total: 2000000, cash: cash, orderedBy: 'Bob Bursar', cancelled: cancelled), 'order')).text;
      final text = await order(false);
      for (final w in ['O-12', 'Kasuku Stationers', 'Paper', 'Pens', '20,000.00', 'Bob Bursar']) {
        expect(text, contains(w), reason: w);
      }
      expect((await order(true)).toUpperCase(), contains('CANCELLED'));
    });
    test('a table with a lot of rows runs over pages, each with its headings, and ends with the sums', () async {
      final rows = [for (var i = 1; i <= 140; i++) ['Account number $i', '$i.00', '${i * 2}.00']];
      final r = await read(await tablePdf(head: head, title: 'Trial balance', subtitle: 'On 14 March 2027', heads: const ['Account', 'Debit', 'Credit'], rows: rows, sums: const ['Total', '9,870.00', '19,740.00']), 'table');
      expect(r.pages, greaterThan(1));
      expect('ACCOUNT'.allMatches(r.text.toUpperCase()).length, greaterThanOrEqualTo(r.pages), reason: 'headings on each page');
      expect(r.text, contains('Account number 140'));
      expect(r.text, contains('19,740.00'));
      expect(r.text, contains('Trial balance'));
    });
    test('an empty table says so and does not fail', () async {
      final r = await read(await tablePdf(head: head, title: 'Nothing', heads: const ['A', 'B'], rows: const []), 'empty');
      expect(r.pages, 1);
    });
    test('statements: one student on each page', () async {
      final students = [for (var i = 1; i <= 3; i++) (name: 'Student $i', number: '10$i', className: 'Grade 7', opening: 0, closing: 100000 * i, rows: [['5 Jan', 'Invoice 1', '1,000.00', '', '1,000.00']])];
      final r = await read(await statementsPdf(head: head, title: 'Fee statements', students: students, cash: cash), 'statements');
      expect(r.pages, 3);
      for (var i = 1; i <= 3; i++) {
        expect(r.text, contains('Student $i'));
      }
    });
  });

  group('payslips', () {
    test('a payslip with statutory deductions and the part the school pays: every part is there, on one page', () async {
      final bytes = await payslipPdf(
        school: 'Sunrise Academy',
        name: 'Tom Teacher',
        month: 202703,
        slip: const {'basic': 3000000, 'net': 2619375},
        lines: const [(kind: 0, name: 'House allowance', amount: 0), (kind: 4, name: 'NSSF', amount: 180000), (kind: 4, name: 'SHIF', amount: 82500), (kind: 4, name: 'Housing levy', amount: 45000), (kind: 4, name: 'PAYE', amount: 73125), (kind: 1, name: 'Staff loan', amount: 0)],
        cash: cash,
        paid: DateTime.utc(2027, 3, 28).millisecondsSinceEpoch,
        how: 'bank',
        reference: 'PAYROLL-3',
        employer: const [(name: 'NSSF (school)', amount: 180000), (name: 'Housing levy (school)', amount: 45000)],
      );
      final r = await read(bytes, 'payslip');
      expect(r.pages, 1);
      for (final w in ['Tom Teacher', '30,000.00', 'NSSF', 'SHIF', 'PAYE', '731.25', 'NSSF (school)', '26,193.75', 'PAYROLL-3']) {
        expect(r.text, contains(w), reason: w);
      }
      for (final h in ['Statutory deductions', 'The school also pays']) {
        expect(r.text.toUpperCase(), contains(h.toUpperCase()), reason: h);
      }
      expect(r.text.toLowerCase().replaceAll(RegExp(r'\s+'), ' '), contains('check them with your accountant'), reason: 'the rates are a starting point and the paper says so');
    });
    test('a payslip without statutory lines does not mention them', () async {
      final r = await read(await payslipPdf(school: 'Sunrise Academy', name: 'Beth Cook', month: 202703, slip: const {'basic': 1000000, 'net': 1000000}, lines: const [], cash: cash), 'payslip_plain');
      expect(r.text.toUpperCase(), isNot(contains('STATUTORY DEDUCTIONS')));
      expect(r.text.toUpperCase(), isNot(contains('THE SCHOOL ALSO PAYS')));
    });
  });

  group('files', () {
    test('csv and excel exports carry the headings, the rows and the sums, with quotes where needed', () {
      final csv = csvOf(['Name', 'Amount'], [['Amina, Ali', '1,250.00'], ['He said "hi"', '2.00']], ['Total', '1,252.00']);
      final table = TableFile.read(Uint8List.fromList(utf8.encode(csv)), 'out.csv');
      expect(table.columns, ['Name', 'Amount']);
      expect(table.rows.first, ['Amina, Ali', '1,250.00']);
      expect(table.rows[1][0], 'He said "hi"');
      final x = TableFile.read(xlsxOf('Sheet', ['Name', 'Amount'], [['Amina', '10.00']]), 'out.xlsx');
      expect(x.rows.first[0], 'Amina');
      expect(double.parse(x.rows.first[1]), 10, reason: 'an amount is a number in the sheet, so that it can be added up');
    });
  });

  group('bank files', () {
    test('dates as banks write them', () {
      int d(int y, int m, int day) => DateTime.utc(y, m, day).millisecondsSinceEpoch;
      expect(readDate('2026-03-14'), d(2026, 3, 14));
      expect(readDate('14/03/2026'), d(2026, 3, 14));
      expect(readDate('14-03-26'), d(2026, 3, 14));
      expect(readDate('14 Mar 2026'), d(2026, 3, 14));
      expect(readDate('14-Mar-2026'), d(2026, 3, 14));
      expect(readDate('14.03.2026'), d(2026, 3, 14));
      expect(readDate('03/14/2026'), d(2026, 3, 14), reason: 'month first when the first number cannot be a day');
      expect(readDate('03/04/2026'), d(2026, 4, 3), reason: 'day first otherwise');
      expect(readDate('03/04/2026', monthFirst: true), d(2026, 3, 4));
      expect(readDate('46095'), d(2026, 3, 14), reason: 'an Excel day number');
      expect(readDate('31/02/2026'), isNull);
      expect(readDate('hello'), isNull);
      expect(readDate(''), isNull);
    });
    test('amounts as banks write them', () {
      expect(readAmount('1,250.50'), 125050);
      expect(readAmount('(1,250.50)'), -125050);
      expect(readAmount('-1250.5'), -125050);
      expect(readAmount('1250.50 DR'), -125050);
      expect(readAmount('1250.50 CR'), 125050);
      expect(readAmount('1 250,00'), 125000);
      expect(readAmount('1.250,50'), 125050);
      expect(readAmount('KES 1,000'), 100000);
      expect(readAmount('0.05'), 5);
      expect(readAmount('abc'), isNull);
      expect(readAmount(''), isNull);
      expect(readAmount('99999999999999999'), isNull, reason: 'bigger than the money can hold');
    });
    test('a statement with odd lines in it: titles above, a bad date, a bad amount, a blank line, a total at the end', () {
      const csv = 'Statement of account\nAccount 0123456789\n\nDate,Description,Debit,Credit,Reference\n'
          '14/03/2026,Deposit John,,5000.00,BNK1\n'
          '15/03/2026,Cheque 123,1500.00,,CHQ123\n'
          'not a date,Mystery,,10.00,\n'
          '16/03/2026,Bad amount,abc,,\n'
          '\n'
          '17/03/2026,"Fee, monthly",25.00,,\n'
          'Total,,1525.00,5000.00,\n';
      final t = TableFile.read(Uint8List.fromList(utf8.encode(csv)), 'bank.csv');
      final cols = guessColumns(t);
      expect(cols[StatementField.date], 0);
      expect(cols[StatementField.money_in], 3);
      expect(cols[StatementField.money_out], 2);
      expect(cols[StatementField.reference], 4);
      final r = readStatement(t, cols);
      expect(r.lines.map((l) => l.cents), [500000, -150000, -2500]);
      expect(r.lines.last.text, 'Fee, monthly');
      expect(r.skipped, 3, reason: 'the bad date, the bad amount and the total line, each counted');
      expect(r.why, isNotEmpty);
    });
    test('one amount column with signs; semicolons; a file with only headings', () {
      final a = TableFile.read(Uint8List.fromList(utf8.encode('Date;Narrative;Amount\n2026-03-01;In;100,00\n2026-03-02;Out;-40,50\n')), 'a.csv');
      final r = readStatement(a, guessColumns(a));
      expect(r.lines.map((l) => l.cents), [10000, -4050]);
      final b = TableFile.read(Uint8List.fromList(utf8.encode('Date,Description,Amount\n')), 'b.csv');
      expect(readStatement(b, guessColumns(b)).lines, isEmpty);
    });
  });
}

// Finance > Reports: the income statement, the balance sheet, cash flow, fee collection (by class, grade, way of paying, day and the person who took it),
// expenditure (by category, department and supplier) and budget against actual, for any period with the period before beside it. On screen, as a PDF, and
// as CSV or Excel. Every figure is read from the school's books, so it agrees with the dashboard, the ledger and the statements. The balance sheet always
// balances; if the data ever made that impossible, the page says by how much and where to look, and never hides it.

import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fin_dashboard.dart' show defaultPeriod;
import 'fin_kit.dart';
import 'fin_pdf.dart';

const _kinds = [
  ('income', 'Income', 'What the school took in and spent over a period, and what was left over.'),
  ('balance', 'Balance', 'What the school has and owes on a day, and what belongs to it.'),
  ('cash', 'Cash', 'Money in and out of the bank, M-Pesa and cash, and what is held at the end.'),
  ('collection', 'Fees', 'Fees collected, by class, grade, way of paying, day or the person who took them.'),
  ('expenditure', 'Spending', 'What was spent, by category, department or supplier.'),
  ('budget', 'Budget', 'What each approved budget planned, what is ordered, what was spent and what is left.'),
];

/// A report ready to show and save: columns, rows (a row may be a heading), sums, and a note.
class Report {
  Report({required this.title, required this.sub, required this.heads, required this.rows, this.sums, this.strong = const {}, this.notes = const [], this.balanced = true});
  final String title;
  final String sub;
  final List<String> heads;
  final List<List<String>> rows;
  final List<String>? sums;
  final Set<int> strong;
  final List<String> notes;
  final bool balanced;
}

class FinReports extends StatefulWidget {
  const FinReports({super.key, this.start});
  final String? start;
  @override
  State<FinReports> createState() => _FinReportsState();
}

class _FinReportsState extends State<FinReports> {
  late String _kind = _kinds.any((k) => k.$1 == widget.start) ? widget.start! : 'income';
  Period? _period;
  bool _compare = true;
  String _by = 'class';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final period = _period ??= defaultPeriod(s.db);
    final kind = _kinds.firstWhere((k) => k.$1 == _kind);
    final byOptions = _kind == 'collection' ? const [('class', 'Class'), ('grade', 'Grade'), ('method', 'Way of paying'), ('day', 'Day'), ('staff', 'Taken by')] : _kind == 'expenditure' ? const [('category', 'Category'), ('department', 'Department'), ('supplier', 'Supplier')] : const <(String, String)>[];
    if (byOptions.isNotEmpty && !byOptions.any((o) => o.$1 == _by)) _by = byOptions.first.$1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Segments<String>(items: [for (final k in _kinds) (k.$1, k.$2)], value: _kind, onChanged: (v) => setState(() => _kind = v)),
      Explain(kind.$3),
      PeriodBar(value: period, onChanged: (p) => setState(() => _period = p)),
      const SizedBox(height: 8),
      if (byOptions.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Segments<String>(items: byOptions, value: _by, onChanged: (v) => setState(() => _by = v))),
      if (_kind != 'budget') switchRow(icon: LucideIcons.arrowLeftRight, title: 'Show the period before beside it', meta: _kind == 'balance' ? 'The day a period before ended' : 'The same number of days just before', value: _compare, onChanged: (v) => setState(() => _compare = v)),
      const SizedBox(height: 8),
      BooksView(
        key: ValueKey('$_kind${period.from}${period.to}$_compare$_by'),
        what: 'reports',
        query: {'kind': _kind, 'from': period.from, 'to': period.to, 'compare': _compare ? 1 : 0, if (byOptions.isNotEmpty) 'by': _by},
        builder: (context, d) => ReportView(report: makeReport(s, _kind, d, period, _compare, byOptions.where((o) => o.$1 == _by).map((o) => o.$2).firstOrNull ?? '')),
      ),
    ]);
  }
}

/// The rows that are headings or totals (the others are indented).
Set<int> _heavy(List<List<String>> rows) => {for (var i = 0; i < rows.length; i++) if (!rows[i][0].startsWith(' ')) i};

String _range(Period p) => '${dayText(p.from)} to ${dayText(p.to)}';

/// Make a [Report] from what the school answered.
Report makeReport(SchoolCtx s, String kind, Map<String, Object?> d, Period p, bool compare, String by) {
  final c = s.cash;
  String m(int? v) => v == null ? '' : c(v);
  switch (kind) {
    case 'balance':
      final prev = d['previous'] == null ? null : (d['previous'] as Map).cast<String, Object?>();
      final heads = ['', 'On ${dayText(p.to)}', if (prev != null) 'On ${dayText(asInt(d['previousOn']))}'];
      List<Map<String, Object?>> both(String k) {
        final now = asRows(d[k]), before = prev == null ? <Map<String, Object?>>[] : asRows(prev[k]);
        final names = {for (final r in [...now, ...before]) '${r['account']}': '${r['name']}'};
        return [for (final e in names.entries) {'name': e.value, 'now': asInt(now.where((r) => '${r['account']}' == e.key).firstOrNull?['amount']), 'before': asInt(before.where((r) => '${r['account']}' == e.key).firstOrNull?['amount'])}];
      }

      final rows = <List<String>>[];
      final strong = <int>{};
      void section(String title, String key, int total, int? before) {
        strong.add(rows.length);
        rows.add([title, '', if (prev != null) '']);
        for (final r in both(key)) {
          rows.add(['  ${r['name']}', c(asInt(r['now'])), if (prev != null) c(asInt(r['before']))]);
        }
        strong.add(rows.length);
        rows.add(['Total ${title.toLowerCase()}', c(total), if (prev != null) c(before ?? 0)]);
      }

      section('Assets', 'assets', asInt(d['totalAssets']), prev == null ? null : asInt(prev['totalAssets']));
      section('Liabilities', 'liabilities', asInt(d['totalLiabilities']), prev == null ? null : asInt(prev['totalLiabilities']));
      section('Equity', 'equity', asInt(d['totalEquity']), prev == null ? null : asInt(prev['totalEquity']));
      rows.add(['  Result so far (income less spending)', c(asInt(d['result'])), if (prev != null) c(asInt(prev['result']))]);
      strong.add(rows.length);
      rows.add(['Liabilities, equity and result', c(asInt(d['totalLiabilities']) + asInt(d['totalEquity']) + asInt(d['result'])), if (prev != null) c(asInt(prev['totalLiabilities']) + asInt(prev['totalEquity']) + asInt(prev['result']))]);
      final ok = d['balanced'] == true;
      return Report(title: 'Balance sheet', sub: 'On ${dayText(p.to)}', heads: heads, rows: rows, strong: strong, balanced: ok, notes: [if (ok) 'It balances: assets are the same as liabilities, equity and the result.' else 'It does NOT balance: the difference is ${c(asInt(d['difference']).abs())}. Look at the trial balance (Accounting > Trial) and at the suspense account for entries that could not be placed.']);
    case 'cash':
      final prev = d['previous'] == null ? null : (d['previous'] as Map).cast<String, Object?>();
      List<List<String>> lines(String key) {
        final now = asRows(d[key]), before = prev == null ? <Map<String, Object?>>[] : asRows(prev[key]);
        final names = {for (final r in [...now, ...before]) '${r['account']}': '${r['name']}'};
        return [for (final e in names.entries) ['  ${e.value}', c(asInt(now.where((r) => '${r['account']}' == e.key).firstOrNull?['amount'])), if (prev != null) c(asInt(before.where((r) => '${r['account']}' == e.key).firstOrNull?['amount']))]];
      }

      final rows = <List<String>>[
        ['Cash at the start', c(asInt(d['opening'])), if (prev != null) c(asInt(prev['opening']))],
        ['Money in', '', if (prev != null) ''],
        ...lines('inflow'),
        ['Total money in', c(asInt(d['totalIn'])), if (prev != null) c(asInt(prev['totalIn']))],
        ['Money out', '', if (prev != null) ''],
        ...lines('outflow'),
        ['Total money out', c(asInt(d['totalOut'])), if (prev != null) c(asInt(prev['totalOut']))],
        ['Cash at the end', c(asInt(d['closing'])), if (prev != null) c(asInt(prev['closing']))],
      ];
      return Report(title: 'Cash flow', sub: _range(p), heads: ['', 'This period', if (prev != null) 'The period before'], rows: rows, strong: _heavy(rows), balanced: d['balanced'] == true, notes: [d['balanced'] == true ? 'Cash at the end is the money held in all the accounts.' : 'Cash at the end differs from the money held in the accounts: look at the cashbooks.']);
    case 'collection':
      final prev = d['previous'] == null ? null : (d['previous'] as Map).cast<String, Object?>();
      final now = asRows(d['rows']), before = prev == null ? <Map<String, Object?>>[] : asRows(prev['rows']);
      final keys = {for (final r in [...now, ...before]) '${r['key']}': '${r['name']}'};
      return Report(title: 'Fees collected by ${by.toLowerCase()}', sub: _range(p), heads: ['', 'Payments', 'Collected', if (prev != null) 'The period before'], rows: [for (final e in keys.entries) [e.value, '${asInt(now.where((r) => '${r['key']}' == e.key).firstOrNull?['count'])}', c(asInt(now.where((r) => '${r['key']}' == e.key).firstOrNull?['amount'])), if (prev != null) c(asInt(before.where((r) => '${r['key']}' == e.key).firstOrNull?['amount']))]], sums: ['Total', '${asInt(d['count'])}', c(asInt(d['total'])), if (prev != null) c(asInt(prev['total']))]);
    case 'expenditure':
      final prev = d['previous'] == null ? null : (d['previous'] as Map).cast<String, Object?>();
      final now = asRows(d['rows']), before = prev == null ? <Map<String, Object?>>[] : asRows(prev['rows']);
      final keys = {for (final r in [...now, ...before]) '${r['key']}': '${r['name']}'};
      return Report(title: 'Spending by ${by.toLowerCase()}', sub: _range(p), heads: ['', 'Spent', if (prev != null) 'The period before'], rows: [for (final e in keys.entries) [e.value, c(asInt(now.where((r) => '${r['key']}' == e.key).firstOrNull?['amount'])), if (prev != null) c(asInt(before.where((r) => '${r['key']}' == e.key).firstOrNull?['amount']))]], sums: ['Total', c(asInt(d['total'])), if (prev != null) c(asInt(prev['total']))]);
    case 'budget':
      final rows = asRows(d['rows']);
      final heads = ['Account', 'Planned', 'Ordered', 'Spent', 'Left'];
      final out = <List<String>>[];
      final strong = <int>{};
      String? last;
      for (final r in rows) {
        final head = '${r['name']}${r['department'] == null ? '' : ' (department)'}';
        if (head != last) {
          strong.add(out.length);
          out.add([head, '', '', '', '']);
          last = head;
        }
        out.add(['  ${r['code']} ${r['accountName']}', m(asInt(r['planned'])), asInt(r['type']) == 4 ? m(asInt(r['promised'])) : '', m(asInt(r['spent'])), m(asInt(r['left']))]);
      }
      return Report(title: 'Budget against actual', sub: _range(p), heads: heads, rows: out, strong: strong, notes: rows.isEmpty ? const ['No approved budget covers this period.'] : const ['Ordered is promised but not yet spent. Left is planned less ordered and spent.']);
    default:
      final prev = d['previous'] == null ? null : (d['previous'] as Map).cast<String, Object?>();
      final heads = ['', 'This period', if (prev != null) 'The period before'];
      List<List<String>> lines(String key) {
        final now = asRows(d[key]);
        return [for (final r in now) ['  ${r['code']} ${r['name']}', c(asInt(r['amount'])), if (prev != null) c(asInt(r['previous']))]];
      }

      final rows = <List<String>>[
        ['Income', '', if (prev != null) ''],
        ...lines('income'),
        ['Total income', c(asInt(d['totalIncome'])), if (prev != null) c(asInt(prev['totalIncome']))],
        ['Spending', '', if (prev != null) ''],
        ...lines('expense'),
        ['Total spending', c(asInt(d['totalExpense'])), if (prev != null) c(asInt(prev['totalExpense']))],
        [asInt(d['result']) >= 0 ? 'Surplus (left over)' : 'Deficit (spent more than came in)', c(asInt(d['result']).abs()), if (prev != null) c(asInt(prev['result']).abs())],
      ];
      return Report(title: 'Income statement', sub: _range(p), heads: heads, rows: rows, strong: _heavy(rows));
  }
}

class ReportView extends StatelessWidget {
  const ReportView({super.key, required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final empty = r.rows.isEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(r.title, style: Ex.heading(size: 18)),
      Text(r.sub, style: Ex.text(size: 13, color: kMuted)),
      const SizedBox(height: 10),
      for (final n in r.notes) Padding(padding: const EdgeInsets.only(bottom: 8), child: Note(n, tint: r.balanced ? Tint.muted : Tint.red)),
      if (empty) const Note('Nothing in this period.') else FinTable(heads: r.heads, wide: [for (var i = 1; i < r.heads.length; i++) i], rows: r.rows, sums: r.sums, strong: r.strong),
      if (!empty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('PDF'), onPressed: () => _pdf(context)),
            OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(LucideIcons.fileSpreadsheet, size: 18), label: const Text('CSV'), onPressed: () => _csv(context)),
            OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(LucideIcons.sheet, size: 18), label: const Text('Excel'), onPressed: () => _xlsx(context)),
          ]),
        ),
    ]);
  }

  /// Numbers in files are plain (no currency, no commas) so a spreadsheet can add them.
  List<List<String>> get _plain => [for (final row in report.rows) [for (final (i, v) in row.indexed) i == 0 ? v.trim() : _num(v)]];
  List<String>? get _plainSums => report.sums == null ? null : [for (final (i, v) in report.sums!.indexed) i == 0 ? v : _num(v)];
  String _num(String v) {
    final t = v.replaceAll(RegExp(r'[^0-9.\-]'), '');
    return t.isEmpty || t == '-' || t == '.' ? '' : t;
  }

  String get _file => report.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

  Future<void> _pdf(BuildContext context) async {
    final head = await letterhead(context);
    final bytes = await tablePdf(head: head, title: report.title, subtitle: report.sub, notes: report.notes, heads: report.heads, rows: report.rows, sums: report.sums, strong: report.strong);
    if (context.mounted) await saveFile(context, title: 'Save the report', name: '$_file.pdf', bytes: bytes, said: 'Saved as a PDF.');
  }

  Future<void> _csv(BuildContext context) async {
    final text = csvOf(report.heads, _plain, _plainSums);
    await saveFile(context, title: 'Save the report', name: '$_file.csv', bytes: Uint8List.fromList(utf8.encode(text)), extensions: const ['csv'], said: 'Saved as a CSV file.');
  }

  Future<void> _xlsx(BuildContext context) async {
    final bytes = xlsxOf(report.title, report.heads, _plain, _plainSums);
    await saveFile(context, title: 'Save the report', name: '$_file.xlsx', bytes: bytes, extensions: const ['xlsx'], said: 'Saved as an Excel file.');
  }
}

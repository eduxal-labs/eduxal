// Finance > Payroll: the school's salaries as before (staff pay, runs, advances and deductions), plus statutory deductions. Kenya's (PAYE with its bands and
// relief, NSSF, SHIF, the housing levy with the employer's part) are kept as RATES with a starting date each, so a change of law is a new row and old
// payslips never change. The calculation is OFF until someone turns it on after looking at the rates, and the page says to check every number with the
// accountant or KRA. Other countries add their own named deductions by amount, percentage or bands. Each month there is a list per deduction to hand in
// (PDF and CSV), what is owed to each body, and the payment of it recorded. The app sends no money.

import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';
import 'salaries.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;
const statNames = {'paye': 'PAYE', 'nssf': 'NSSF', 'shif': 'SHIF', 'housing': 'Housing levy'};

class FinPayroll extends StatefulWidget {
  const FinPayroll({super.key, this.start});
  final String? start;
  @override
  State<FinPayroll> createState() => _FinPayrollState();
}

class _FinPayrollState extends State<FinPayroll> {
  String _sal = 'staff';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return Subs(
      start: widget.start,
      items: [('salaries', 'Salaries'), if (a.anywhere('stat_rates', 'list')) ('statutory', 'Statutory')],
      build: (context, key) => key == 'statutory' ? const StatutoryTab() : SalariesTab(sub: _sal, onSub: (v) => setState(() => _sal = v)),
    );
  }
}

String rateWords(SchoolCtx s, Map<String, Object?> r) {
  String pct(Object? bp) => '${((bp as int? ?? 0) / 100).toStringAsFixed((bp ?? 0) % 100 == 0 ? 0 : 2)}%';
  switch (r['mode']) {
    case 1:
      return '${s.cash(r['amount'] as int?)} each month';
    case 2:
      return 'Bands${r['relief'] != null ? ', less ${s.cash(r['relief'] as int?)} relief' : ''}';
    default:
      return '${pct(r['rate'])} of pay${r['low'] != null ? ', at least ${s.cash(r['low'] as int?)}' : ''}${r['high'] != null ? ', pay counted up to ${s.cash(r['high'] as int?)}' : ''}${r['employer'] != null ? ', the school adds ${pct(r['employer'])}' : ''}';
  }
}

class StatutoryTab extends StatefulWidget {
  const StatutoryTab({super.key});
  @override
  State<StatutoryTab> createState() => _StatutoryTabState();
}

class _StatutoryTabState extends State<StatutoryTab> {
  int _month = () {
    final d = DateTime.now();
    return d.year * 100 + d.month;
  }();

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<(bool, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'finrules', 'stat_rates', 'remits'},
      query: (db, s) => ((db.value('SELECT statutory FROM finrules LIMIT 1') as int?) == 1, db.select('SELECT * FROM stat_rates ORDER BY code, starts DESC'), db.select('SELECT * FROM remits ORDER BY day DESC, number DESC LIMIT 100')),
      builder: (context, d) {
        final (on, rates, remits) = d;
        final codes = {for (final r in rates) '${r['code']}'}.toList()..sort();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Note('The rates below are starting points. Laws change: check every rate with your accountant or KRA before you turn the calculation on, and add a new rate (with its starting date) when a law changes. Payslips already made never change.', tint: Tint.amber),
          const SizedBox(height: 10),
          switchRow(
            icon: Icons.account_balance_outlined,
            tint: on ? Tint.teal : Tint.muted,
            title: 'Work out statutory deductions in payslips',
            meta: on ? 'On. New salary runs take these deductions off the pay.' : 'Off. Payslips take off only what you set for each person.',
            value: on,
            onChanged: a.anywhere('finrules', 'set')
                ? (v) async {
                    if (v && rates.isEmpty) return done('Add the rates first (or load Kenya\'s starting rates).');
                    if (!await sure(context, title: v ? 'Turn the calculation on?' : 'Turn the calculation off?', body: v ? 'New salary runs will take PAYE, NSSF and the others off the pay from the rates below. Have you checked them with your accountant or KRA? Runs already made do not change.' : 'New salary runs will not take statutory deductions off. Runs already made do not change.', yes: v ? 'Turn on' : 'Turn off')) return;
                    s.sync.act('finrules', 'set', FinrulesSet(statutory: v), what: 'Statutory deductions turned ${v ? 'on' : 'off'}', local: (l) => l.put('finrules', {...?s.db.first('SELECT * FROM finrules LIMIT 1'), 'statutory': v ? 1 : 0}));
                  }
                : null,
          ),
          Group(title: 'Rates', top: 18, empty: 'No rates yet. Load Kenya\'s starting rates, or add your own named deduction.', children: [
            for (final code in codes) ...[
              // Newest first: the one in force is the latest that has started.
              for (final (r, now) in [for (final r in rates.where((r) => r['code'] == code)) (r, rates.where((x) => x['code'] == code && (x['starts'] as int) <= _now()).firstOrNull)])
                Item(
                  icon: Icons.account_balance_outlined,
                  tint: r == now ? Tint.ink : Tint.muted,
                  title: '${r['name']} (${code.toUpperCase()}) · from ${dayText(r['starts'] as int?)}',
                  meta: '${rateWords(s, r)}${r['before'] == 1 ? ' · taken off before the bands' : ''}${r['note'] != null ? '\n${r['note']}' : ''}',
                  tag: (r['starts'] as int) > _now() ? 'to come' : r == now ? 'in force' : 'older',
                  tagTint: r == now ? Tint.teal : Tint.muted,
                ),
            ],
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (a.anywhere('stat_rates', 'add')) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.add, size: 18), label: const Text('Add a rate'), onPressed: () => addRate(context)),
            if (a.anywhere('stat_rates', 'kenya') && !{'paye', 'nssf', 'shif', 'housing'}.every(codes.contains)) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(LucideIcons.download, size: 18), label: const Text('Load Kenya\'s starting rates'), onPressed: () async {
              if (!await sure(context, title: 'Load Kenya\'s starting rates?', body: 'PAYE with its bands and relief, NSSF, SHIF and the housing levy, from 1 January 2025. They are only a starting point: check each with your accountant or KRA. The calculation stays off until you turn it on.', yes: 'Load them')) return;
              s.sync.act('stat_rates', 'kenya', StatRatesKenya(ids: [for (var i = 0; i < 4; i++) newId()]), what: 'Loaded Kenya\'s starting rates');
            }),
          ]),
          const SizedBox(height: 20),
          GroupTitle('To hand in each month'),
          Field(
            label: 'Month',
            child: ExDateField(
              label: 'Month',
              showLabel: false,
              value: DateTime(_month ~/ 100, _month % 100),
              first: DateTime(2020),
              last: DateTime.now(),
              format: (d) => monthName(d.year * 100 + d.month),
              onChanged: (d) => setState(() => _month = d.year * 100 + d.month),
            ),
          ),
          if (a.anywhere('ledger', 'view')) HandIn(month: _month, remitsCount: remits.length),
          if (remits.isNotEmpty)
            Group(title: 'Paid to the bodies', top: 18, children: [
              for (final r in remits.take(30))
                Item(icon: Icons.payments_outlined, tint: r['reverses'] != null ? Tint.muted : Tint.teal, title: '${r['reverses'] != null ? 'Reversal · ' : ''}${statNames['${r['code']}'] ?? '${r['code']}'.toUpperCase()} · ${s.cash(r['amount'] as int?)}', meta: '${dayText(r['day'] as int?)}${r['month'] != null ? ' · for ${monthName(r['month'] as int)}' : ''} · ${methodNames[((r['method'] as int?) ?? 0).clamp(0, 5)]}${r['reference'] != null ? ' · ${r['reference']}' : ''}', trailing: r['reverses'] == null && a.anywhere('remits', 'reverse') ? tipButton('Reverse', Icons.undo, () => reverseRemit(context, r)) : null),
            ]),
        ]);
      },
    );
  }
}

/// A month's deductions per body: what to hand in (people and amounts), what is owed and what was paid.
class HandIn extends StatelessWidget {
  const HandIn({super.key, required this.month, required this.remitsCount});
  final int month;
  final int remitsCount;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return BooksView(
      what: 'statutory',
      query: {'month': month},
      refresh: remitsCount,
      builder: (context, d) {
        final rows = asRows(d['rows']), totals = asRows(d['totals']);
        if (!(d['paid'] == true)) return Padding(padding: const EdgeInsets.only(top: 8), child: Note('${monthName(month)} has no salary run that is paid yet, so there is nothing to hand in.', tint: Tint.muted));
        if (rows.isEmpty) return const Note('No statutory deductions were taken in this month.', tint: Tint.muted);
        final owed = asInt(d['owed']), paid = asInt(d['remitted']);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Figures(children: [Figure(label: 'To pay in all', value: c(owed)), Figure(label: 'Paid', value: c(paid), tint: Tint.teal), Figure(label: 'Still owed', value: c(owed - paid), tint: owed - paid > 0 ? Tint.amber : Tint.ink)]),
          const SizedBox(height: 12),
          for (final t in totals)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                GroupTitle('${statNames['${t['code']}'] ?? '${t['code']}'.toUpperCase()} · ${asInt(t['people'])} people'),
                FinTable(
                  heads: const ['Name', 'Pay', 'Employee', 'School'],
                  wide: const [1, 2, 3],
                  rows: [for (final r in rows.where((r) => r['code'] == t['code'])) ['${r['name']}', c(asInt(r['base'])), c(asInt(r['employee'])), c(asInt(r['employer']))]],
                  sums: ['Total', '', c(asInt(t['employee'])), c(asInt(t['employer']))],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('PDF'), onPressed: () => _pdf(context, '${t['code']}', rows.where((r) => r['code'] == t['code']).toList(), t)),
                    OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)), icon: const Icon(LucideIcons.fileSpreadsheet, size: 18), label: const Text('CSV'), onPressed: () => _csv(context, '${t['code']}', rows.where((r) => r['code'] == t['code']).toList())),
                    if (a.anywhere('remits', 'pay') && asInt(t['employee']) + asInt(t['employer']) > asInt(t['remitted'])) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 44)), icon: const Icon(Icons.payments_outlined, size: 18), label: const Text('Record the payment'), onPressed: () => payRemit(context, '${t['code']}', asInt(t['employee']) + asInt(t['employer']) - asInt(t['remitted']), month)),
                  ]),
                ),
              ]),
            ),
        ]);
      },
    );
  }

  Future<void> _pdf(BuildContext context, String code, List<Map<String, Object?>> rows, Map<String, Object?> t) async {
    final s = School.of(context), c = s.cash, head = await letterhead(context);
    final bytes = await tablePdf(head: head, title: '${statNames[code] ?? code.toUpperCase()} for ${monthName(month)}', subtitle: 'To hand in. ${asInt(t['people'])} people', heads: const ['Name', 'Pay', 'Employee', 'School'], rows: [for (final r in rows) ['${r['name']}', c(asInt(r['base'])), c(asInt(r['employee'])), c(asInt(r['employer']))]], sums: ['Total', '', c(asInt(t['employee'])), c(asInt(t['employer']))], footer: ['Total to pay in: ${c(asInt(t['employee']) + asInt(t['employer']))}']);
    if (context.mounted) await saveFile(context, title: 'Save the list', name: '${code}-$month.pdf', bytes: bytes, said: 'Saved as a PDF.');
  }

  Future<void> _csv(BuildContext context, String code, List<Map<String, Object?>> rows) async {
    final text = csvOf(const ['Name', 'Pay', 'Employee', 'School'], [for (final r in rows) ['${r['name']}', plainMoney(asInt(r['base'])), plainMoney(asInt(r['employee'])), plainMoney(asInt(r['employer']))]]);
    await saveFile(context, title: 'Save the list', name: '${code}-$month.csv', bytes: Uint8List.fromList(text.codeUnits.every((x) => x < 128) ? text.codeUnits : utf8.encode(text)), extensions: const ['csv'], said: 'Saved as a CSV file.');
  }
}

Future<void> payRemit(BuildContext context, String code, int owed, int month) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Record the payment of ${statNames[code] ?? code.toUpperCase()}',
    intro: 'Record what the school paid in for ${monthName(month)}. The app sends no money; this is for the books.',
    submit: 'Record',
    fields: [
      FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: plainMoney(owed)),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: methodOptions()),
      FieldSpec('account', 'From which account', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', hint: 'Needed for M-Pesa, bank and cheque', max: 80),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), m = int.parse(v.text('method') ?? '2'), ref = v.text('reference'), acc = v.text('account');
      if ((m == 1 || m == 2 || m == 3) && ref == null) throw ApiError(0, 'bad_args', 'Give the reference of the payment.');
      if (!await sure(context, title: 'Record ${s.cash(amount)}?', body: '${s.cash(amount)} was paid to ${statNames[code] ?? code.toUpperCase()} for ${monthName(month)}.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
      s.sync.act('remits', 'pay', RemitsPay(id: newId(), code: code, month: Int64(month), amount: Int64(amount), method: Int64(m), account: acc == null ? null : bytesOf(acc), day: Int64(v.ms('day') ?? _midnight(_now())), reference: ref), what: 'Recorded ${s.cash(amount)} paid to ${statNames[code] ?? code}');
    },
  );
  if (ok) done('Recorded.', offline: !s.sync.online);
}

Future<void> reverseRemit(BuildContext context, Map<String, Object?> r) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Reverse the payment', intro: 'It stays in the books with your reason, and the amount is owed again.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    if (!await sure(context, title: 'Reverse ${s.cash(r['amount'] as int?)}?', body: 'Take back the payment of ${s.cash(r['amount'] as int?)} to ${statNames['${r['code']}'] ?? r['code']}.', yes: 'Reverse', danger: true)) throw ApiError(0, 'cancelled', 'Not reversed.');
    s.sync.act('remits', 'reverse', RemitsReverse(id: r['id'] as List<int>, reversal: newId(), reason: v.text('reason')!), what: 'Reversed a payment of a deduction');
  });
  if (ok) done('Reversed.', offline: !s.sync.online);
}

/// A rate: what a deduction takes from the pay, from a starting date. A change of law is a new rate from its date; the old one stays.
Future<void> addRate(BuildContext context) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Add a rate',
    intro: 'A deduction taken from pay, from a starting day. When a rate changes, add the new one with its day: the old one stays, and payslips already made do not change.',
    submit: 'Add',
    fields: [
      const FieldSpec('code', 'Short code', required: true, max: 20, hint: 'Small letters: paye, nssf, sacco, union'),
      const FieldSpec('name', 'Name', required: true, max: 40),
      FieldSpec('starts', 'Starts on', type: FieldType.date, required: true, value: _midnight(_now())),
      FieldSpec('mode', 'How it is worked out', type: FieldType.select, required: true, value: '0', options: const [('0', 'A percentage of pay'), ('1', 'A fixed amount'), ('2', 'Bands of pay (like income tax)')]),
      const FieldSpec('rate', 'Percentage', hint: 'For a percentage: 6 or 2.75', max: 8),
      const FieldSpec('amount', 'Amount', type: FieldType.money, hint: 'For a fixed amount'),
      const FieldSpec('low', 'At least', type: FieldType.money, hint: 'A percentage never takes less than this'),
      const FieldSpec('high', 'Pay counted up to', type: FieldType.money, hint: 'Pay above this is not counted'),
      const FieldSpec('employer', 'The school adds (percentage)', hint: 'The employer\'s share of the same pay', max: 8),
      const FieldSpec('bands', 'Bands', type: FieldType.textarea, hint: 'One band a line: up to amount, percentage. The last line has no top. Example:\n24000, 10\n32333, 25\n, 30', max: 600),
      const FieldSpec('relief', 'Relief each month', type: FieldType.money, hint: 'Taken off the tax from bands'),
      const FieldSpec('before', 'Taken off the pay before the bands are worked out', type: FieldType.checkbox),
      const FieldSpec('note', 'Note', max: 300),
    ],
    onSubmit: (v) async {
      int? bp(String? t) {
        final x = (t ?? '').trim().replaceAll('%', '');
        if (x.isEmpty) return null;
        final n = double.tryParse(x);
        if (n == null || n < 0 || n > 100) throw ApiError(0, 'bad_args', 'A percentage is a number from 0 to 100.');
        return (n * 100).round();
      }

      final mode = int.parse(v.text('mode') ?? '0');
      String? bands;
      if (mode == 2) {
        final list = <List<Object?>>[];
        for (final line in (v.text('bands') ?? '').split('\n')) {
          if (line.trim().isEmpty) continue;
          final p = line.split(',');
          if (p.length != 2) throw ApiError(0, 'bad_args', 'Each band is "up to amount, percentage". The last has no amount: ", 30".');
          final up = p[0].trim().isEmpty ? null : centsFrom(p[0]);
          if (p[0].trim().isNotEmpty && up == null) throw ApiError(0, 'bad_args', '"${p[0]}" is not an amount.');
          list.add([up, bp(p[1])]);
        }
        if (list.isEmpty) throw ApiError(0, 'bad_args', 'Give the bands.');
        bands = jsonEncode(list);
      }
      final rate = bp(v.text('rate')), amount = centsFrom(v.text('amount')), low = centsFrom(v.text('low')), high = centsFrom(v.text('high')), relief = centsFrom(v.text('relief'));
      s.sync.act(
        'stat_rates',
        'add',
        StatRatesAdd(id: newId(), code: v.text('code')!.toLowerCase(), name: v.text('name')!, starts: Int64(v.ms('starts') ?? _midnight(_now())), mode: Int64(mode), rate: rate == null ? null : Int64(rate), amount: amount == null ? null : Int64(amount), bands: bands, low: low == null ? null : Int64(low), high: high == null ? null : Int64(high), employer: bp(v.text('employer')) == null ? null : Int64(bp(v.text('employer'))!), relief: relief == null ? null : Int64(relief), before: v.flag('before'), note: v.text('note')),
        what: 'Added the rate ${v.text('name')}',
      );
    },
  );
  if (ok) done('Added.', offline: !s.sync.online);
}

// Finance > Bank: the school's cash, bank, M-Pesa and petty cash accounts, a cashbook for each, reconciliation against a bank statement (typed in, or read
// from a CSV or Excel file with the columns chosen; matches are suggested, ticked off, bank charges added on the spot; the difference must be zero to
// finish; finished ones are kept and printed), petty cash with its float and the person who holds it, and transfers between accounts.
// The app records money moved; it moves none.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/table_file.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fin_accounts.dart' show LedgerOf, JournalPage;
import 'fin_dashboard.dart' show defaultPeriod;
import 'fin_forms.dart';
import 'fin_import.dart';
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;
const bankKinds = ['Cash', 'Bank', 'M-Pesa', 'Petty cash'];
final _bankIcons = [Icons.payments_outlined, Icons.account_balance_outlined, Icons.phone_android, LucideIcons.wallet];

class FinBank extends StatelessWidget {
  const FinBank({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return Subs(
      start: start,
      items: [
        ('accounts', 'Accounts'),
        ('cashbook', 'Cashbook'),
        if (a.anywhere('recons', 'list')) ('reconcile', 'Reconcile'),
        ('petty', 'Petty'),
        if (a.anywhere('moves', 'list')) ('transfers', 'Transfers'),
      ],
      top: (context, key) => ActionBar(actions: [
        if (key == 'accounts') ('Add an account', Icons.add, a.anywhere('bankaccts', 'add') ? () => openBankForm(context) : null, true),
        if (key == 'reconcile') ('Reconcile an account', Icons.add, a.anywhere('recons', 'start') ? () => startRecon(context) : null, true),
        if (key == 'transfers') ('Move money', Icons.add, a.anywhere('moves', 'post') ? () => openTransfer(context) : null, true),
        if (key == 'petty') ('Top up petty cash', Icons.add, a.anywhere('moves', 'post') ? () => openTransfer(context, petty: true) : null, true),
      ]),
      build: (context, key) => switch (key) {
        'cashbook' => const CashbookTab(),
        'reconcile' => const ReconList(),
        'petty' => const PettyTab(),
        'transfers' => const MovesList(),
        _ => const BankAccounts(),
      },
    );
  }
}

// ---- the accounts ----

Future<void> openBankForm(BuildContext context, {Map<String, Object?>? bank}) async {
  final s = School.of(context);
  final people = s.db.select('SELECT s.user AS id, u.name FROM staff s JOIN users u ON u.id = s.user WHERE s.status = 0 ORDER BY u.name');
  final ok = await openForm(
    context,
    title: bank == null ? 'Add a money account' : 'Change the account',
    intro: 'A place the school keeps money: the cash box, a bank account, an M-Pesa paybill or till, a petty cash tin. It has its own account in the books.',
    submit: bank == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 60, value: bank?['name']),
      if (bank == null) FieldSpec('kind', 'What kind', type: FieldType.select, required: true, value: '1', options: [for (var i = 0; i < bankKinds.length; i++) ('$i', bankKinds[i])]),
      FieldSpec('number', 'Account or till number', max: 40, value: bank?['number']),
      FieldSpec('holder', 'Held by (for petty cash)', type: FieldType.select, value: bank?['holder'] == null ? '' : hexOf(bank!['holder']), options: [('', 'Nobody in particular'), for (final p in people) (hexOf(p['id']), p['name'] as String)]),
      FieldSpec('float', 'Float (petty cash kept in the tin)', type: FieldType.money, value: bank?['float'] == null ? null : plainMoney(bank!['float'] as int)),
    ],
    onSubmit: (v) async {
      final holder = v.text('holder'), float = centsFrom(v.text('float'));
      if (bank == null) {
        final id = newId();
        s.sync.act('bankaccts', 'add', BankacctsAdd(id: id, name: v.text('name')!, kind: Int64(int.parse(v.text('kind') ?? '1')), number: v.text('number'), holder: holder == null ? null : bytesOf(holder), float: float == null ? null : Int64(float)), what: 'Added the account ${v.text('name')}');
      } else {
        s.sync.act('bankaccts', 'edit', BankacctsEdit(id: bank['id'] as List<int>, name: v.text('name'), number: v.text('number'), holder: holder == null ? null : bytesOf(holder), float: float == null ? null : Int64(float)), what: 'Changed the account ${v.text('name')}', local: (l) => l.put('bankaccts', {...bank, 'name': v.text('name'), 'number': v.text('number'), 'holder': holder == null ? null : bytesOf(holder), 'float': float}));
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class BankAccounts extends StatelessWidget {
  const BankAccounts({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'bankaccts', 'users'},
      query: (db, s) => db.select('SELECT b.*, u.name AS hname FROM bankaccts b LEFT JOIN users u ON u.id = b.holder ORDER BY b.closed, b.kind, b.name'),
      builder: (context, rows) => BooksView(
        what: 'dashboard',
        refresh: rows.length,
        builder: (context, d) {
          final balances = {for (final r in asRows((d['cash'] as Map)['accounts'])) '${r['id']}': asInt(r['balance'])};
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Explain('Each account has its own balance in the books. Open one to see its cashbook, the list of everything that went in and out.'),
            Group(title: 'Money accounts', top: 8, children: [
              for (final b in rows)
                Item(
                  icon: _bankIcons[((b['kind'] as int?) ?? 0).clamp(0, 3)],
                  tint: b['closed'] == 1 ? Tint.muted : Tint.ink,
                  title: '${b['name']}',
                  meta: '${bankKinds[((b['kind'] as int?) ?? 0).clamp(0, 3)]}${b['number'] != null ? ' · ${b['number']}' : ''}${b['hname'] != null ? ' · held by ${b['hname']}' : ''}${b['closed'] == 1 ? ' · closed' : ''}',
                  right: b['closed'] == 1 ? null : s.cash(balances[hexOf(b['id'])] ?? 0),
                  chevron: true,
                  onTap: () => go(context, BankPage(id: hexOf(b['id']))),
                ),
            ]),
            if (a.anywhere('ledger', 'view') && rows.where((b) => b['closed'] != 1).length > 1)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text('All together: ${s.cash(balances.values.fold<int>(0, (t, v) => t + v))}', style: Ex.text(size: 13, color: kMuted))),
          ]);
        },
      ),
    );
  }
}

class BankPage extends StatelessWidget {
  const BankPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'bankaccts'},
      query: (db, s) => db.first('SELECT * FROM bankaccts WHERE id = ?', [bytesOf(id)]),
      builder: (context, b) {
        if (b == null) return const DrillPage(title: 'Account', children: [Note('This account is not here.')]);
        return DrillPage(
          title: '${b['name']}',
          subtitle: 'Cashbook · ${bankKinds[((b['kind'] as int?) ?? 0).clamp(0, 3)]}',
          actions: [
            if (a.anywhere('bankaccts', 'edit')) tipButton('Change', Icons.edit_outlined, () => openBankForm(context, bank: b)),
            if (a.anywhere('bankaccts', b['closed'] == 1 ? 'reopen' : 'close')) tipButton(b['closed'] == 1 ? 'Open again' : 'Close', b['closed'] == 1 ? LucideIcons.lockOpen : Icons.lock_outline, () async {
              if (b['closed'] != 1 && !await sure(context, title: 'Close ${b['name']}?', body: 'An account with money in it cannot be closed: move the money first.', yes: 'Close', danger: true)) return;
              s.sync.act('bankaccts', b['closed'] == 1 ? 'reopen' : 'close', b['closed'] == 1 ? BankacctsReopen(id: b['id'] as List<int>) : BankacctsClose(id: b['id'] as List<int>), what: 'Changed ${b['name']}', local: (l) => l.put('bankaccts', {...b, 'closed': b['closed'] == 1 ? 0 : 1}));
            }),
          ],
          children: [CashbookOf(bank: b)],
        );
      },
    );
  }
}

// ---- the cashbook ----

class CashbookTab extends StatefulWidget {
  const CashbookTab({super.key});
  @override
  State<CashbookTab> createState() => _CashbookTabState();
}

class _CashbookTabState extends State<CashbookTab> {
  String? _bank;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final banks = s.db.select('SELECT * FROM bankaccts WHERE closed = 0 ORDER BY kind, name');
    if (banks.isEmpty) return const Note('There are no money accounts yet.');
    final bank = banks.firstWhere((b) => hexOf(b['id']) == _bank, orElse: () => banks.first);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('The cashbook of an account lists money in (debit) and out (credit) with the balance after each entry.'),
      Field(label: 'Account', child: DropdownButtonFormField<String>(initialValue: hexOf(bank['id']), isExpanded: true, decoration: box(), items: [for (final b in banks) DropdownMenuItem(value: hexOf(b['id']), child: Text('${b['name']}'))], onChanged: (v) => setState(() => _bank = v))),
      CashbookOf(key: ValueKey(hexOf(bank['id'])), bank: bank),
    ]);
  }
}

class CashbookOf extends StatefulWidget {
  const CashbookOf({super.key, required this.bank});
  final Map<String, Object?> bank;
  @override
  State<CashbookOf> createState() => _CashbookOfState();
}

class _CashbookOfState extends State<CashbookOf> {
  Period? _period;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final period = _period ??= defaultPeriod(s.db);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PeriodBar(value: period, onChanged: (p) => setState(() => _period = p)),
      const SizedBox(height: 12),
      LedgerOf(key: ValueKey('${hexOf(widget.bank['account'])}${period.from}${period.to}'), account: hexOf(widget.bank['account']), period: period),
    ]);
  }
}

// ---- transfers ----

Future<void> openTransfer(BuildContext context, {bool petty = false}) async {
  final s = School.of(context);
  final banks = s.db.select('SELECT id, name, kind FROM bankaccts WHERE closed = 0 ORDER BY kind, name');
  final tins = banks.where((b) => b['kind'] == 3).toList();
  if (banks.length < 2) return done('Add a second account first.');
  final ok = await openForm(
    context,
    title: petty ? 'Top up petty cash' : 'Move money',
    intro: 'Records money moved between two of the school\'s accounts: the bank to petty cash, the cash box to the bank. The app moves no money itself.',
    submit: 'Record',
    fields: [
      FieldSpec('src', 'From', type: FieldType.select, required: true, value: hexOf(banks.firstWhere((b) => b['kind'] == 1, orElse: () => banks.first)['id']), options: [for (final b in banks) (hexOf(b['id']), '${b['name']}')]),
      FieldSpec('dst', 'To', type: FieldType.select, required: true, value: hexOf((petty && tins.isNotEmpty ? tins.first : banks.last)['id']), options: [for (final b in banks) (hexOf(b['id']), '${b['name']}')]),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('reference', 'Reference', max: 80),
      const FieldSpec('note', 'Note', max: 300),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), src = v.text('src')!, dst = v.text('dst')!;
      if (src == dst) throw ApiError(0, 'bad_args', 'Choose two different accounts.');
      String nameOf(String id) => '${banks.firstWhere((b) => hexOf(b['id']) == id)['name']}';
      if (!await sure(context, title: 'Move ${s.cash(amount)}?', body: 'Record ${s.cash(amount)} moved from ${nameOf(src)} to ${nameOf(dst)}.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
      s.sync.act('moves', 'post', MovesPost(id: newId(), day: Int64(v.ms('day') ?? _midnight(_now())), src: bytesOf(src), dst: bytesOf(dst), amount: Int64(amount), reference: v.text('reference'), note: v.text('note')), what: 'Moved ${s.cash(amount)} from ${nameOf(src)} to ${nameOf(dst)}');
    },
  );
  if (ok) done('Recorded.', offline: !s.sync.online);
}

class MovesList extends StatelessWidget {
  const MovesList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'moves', 'bankaccts', 'counters'},
      query: (db, s) => db.select('SELECT m.*, a.name AS sname, b.name AS dname, (SELECT 1 FROM moves r WHERE r.reverses = m.id) AS reversed FROM moves m JOIN bankaccts a ON a.id = m.src JOIN bankaccts b ON b.id = m.dst ORDER BY m.day DESC, m.number DESC LIMIT 800'),
      builder: (context, rows) => FinList(
        id: 'fin-moves',
        what: 'transfers',
        rows: rows,
        text: (m) => '${m['sname']} ${m['dname']} ${m['reference'] ?? ''} ${m['note'] ?? ''}',
        empty: const EmptyPage(icon: Icons.swap_horiz, title: 'No transfers yet', body: 'Moving money from the bank to petty cash, or from the cash box to the bank, is recorded here.'),
        item: (context, m) => Item(
          icon: m['reverses'] != null ? Icons.undo : Icons.swap_horiz,
          tint: m['reverses'] != null || m['reversed'] == 1 ? Tint.muted : Tint.ink,
          title: '${m['sname']} to ${m['dname']} · ${s.cash(m['amount'] as int?)}',
          meta: '${dayText(m['day'] as int?)} · ${(s.db.value('SELECT prefix FROM counters WHERE kind = 6') as String?) ?? 'TR-'}${'${m['number']}'.padLeft(5, '0')}${m['reference'] != null ? ' · ${m['reference']}' : ''}${m['reverses'] != null ? ' · reversal: ${m['reason']}' : m['reversed'] == 1 ? ' · reversed' : ''}',
          trailing: m['reverses'] == null && m['reversed'] != 1 && a.anywhere('moves', 'reverse') ? tipButton('Reverse', Icons.undo, () => _reverse(context, m)) : null,
        ),
      ),
    );
  }

  Future<void> _reverse(BuildContext context, Map<String, Object?> m) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Reverse the transfer', intro: 'The money moves back. Both stay in the books, with your reason.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      if (!await sure(context, title: 'Reverse ${s.cash(m['amount'] as int?)}?', body: 'Put ${s.cash(m['amount'] as int?)} back from ${m['dname']} to ${m['sname']}.', yes: 'Reverse', danger: true)) throw ApiError(0, 'cancelled', 'Not reversed.');
      s.sync.act('moves', 'reverse', MovesReverse(id: m['id'] as List<int>, reversal: newId(), reason: v.text('reason')!), what: 'Reversed a transfer');
    });
    if (ok) done('Reversed.', offline: !s.sync.online);
  }
}

// ---- petty cash ----

class PettyTab extends StatelessWidget {
  const PettyTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'bankaccts', 'users'},
      query: (db, s) => db.select('SELECT b.*, u.name AS hname FROM bankaccts b LEFT JOIN users u ON u.id = b.holder WHERE b.kind = 3 AND b.closed = 0 ORDER BY b.name'),
      builder: (context, tins) => BooksView(
        what: 'dashboard',
        refresh: tins.length,
        builder: (context, d) {
          final balances = {for (final r in asRows((d['cash'] as Map)['accounts'])) '${r['id']}': asInt(r['balance'])};
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Explain('Petty cash is a small tin for everyday spending. It has a float (what it should hold), one person who holds it, a top-up from the bank when it runs low, and a receipt for everything spent from it.'),
            if (tins.isEmpty)
              EmptyPage(icon: LucideIcons.wallet, title: 'No petty cash yet', body: 'Add an account of the kind "Petty cash" with its float and the person who holds it.', addIcon: a.anywhere('bankaccts', 'add') ? Icons.add : null, addLabel: a.anywhere('bankaccts', 'add') ? 'Add petty cash' : null, onAdd: a.anywhere('bankaccts', 'add') ? () => openBankForm(context) : null)
            else
              for (final t in tins)
                Group(title: '${t['name']}', top: 14, children: [
                  Builder(builder: (c) {
                    final bal = balances[hexOf(t['id'])] ?? 0, float = t['float'] as int?;
                    return Column(children: [
                      Item(icon: LucideIcons.wallet, title: 'In the tin', right: s.cash(bal), meta: t['hname'] == null ? 'Nobody holds it yet' : 'Held by ${t['hname']}'),
                      if (float != null) Item(icon: Icons.savings_outlined, tint: bal < float ? Tint.amber : Tint.teal, title: 'Float', right: s.cash(float), meta: bal < float ? 'Top up by ${s.cash(float - bal)}' : 'The tin is full'),
                      if (a.anywhere('expenses', 'post')) Item(icon: Icons.add, title: 'Spend from it', meta: 'Record an expense paid from petty cash, with its receipt', chevron: true, onTap: () => _spend(context, t)),
                      Item(icon: Icons.menu_book_outlined, title: 'Cashbook', chevron: true, onTap: () => go(context, BankPage(id: hexOf(t['id'])))),
                    ]);
                  }),
                ]),
          ]);
        },
      ),
    );
  }

  Future<void> _spend(BuildContext context, Map<String, Object?> tin) async {
    final s = School.of(context);
    final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
    final ok = await openForm(
      context,
      title: 'Spend from ${tin['name']}',
      intro: 'It is an expense paid in cash from the tin. Add the photo of the receipt on the expense afterwards.',
      submit: 'Record',
      fields: [
        FieldSpec('category', 'Category', type: FieldType.select, required: true, value: hexOf(cats.first['id']), options: [for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
        const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
        const FieldSpec('payee', 'Paid to', required: true, max: 80),
        FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
        const FieldSpec('note', 'What for', max: 300),
      ],
      onSubmit: (v) async {
        final amount = needCents(v.text('amount')), id = newId(), day = v.ms('day') ?? _midnight(_now());
        if (!await sure(context, title: 'Record ${s.cash(amount)}?', body: 'Spend ${s.cash(amount)} from ${tin['name']} on ${v.text('payee')}.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
        s.sync.act('expenses', 'post', ExpensesPost(id: id, category: bytesOf(v.text('category')!), day: Int64(day), amount: Int64(amount), payee: v.text('payee')!, method: Int64(0), note: v.text('note'), account: tin['id'] as List<int>), what: 'Spent ${s.cash(amount)} from petty cash', local: (l) => l.put('expenses', {'id': id, 'category': bytesOf(v.text('category')!), 'day': day, 'amount': amount, 'payee': v.text('payee'), 'method': 0, 'note': v.text('note'), 'staff': s.meBytes, 'created': _now(), 'account': tin['id']}));
      },
    );
    if (ok) done('Recorded.', offline: !s.sync.online);
  }
}

// ---- reconciliation ----

Future<void> startRecon(BuildContext context) async {
  final s = School.of(context);
  final banks = s.db.select('SELECT id, name FROM bankaccts WHERE closed = 0 AND kind <> 0 ORDER BY kind, name');
  if (banks.isEmpty) return done('Add a bank or M-Pesa account first.');
  final now = DateTime.now();
  final ok = await openForm(
    context,
    title: 'Reconcile an account',
    intro: 'Match the school\'s books with the bank\'s statement for a period. Type the statement\'s opening and closing balances; add its lines next, from a file or by hand.',
    submit: 'Start',
    fields: [
      FieldSpec('bank', 'Account', type: FieldType.select, required: true, value: hexOf(banks.first['id']), options: [for (final b in banks) (hexOf(b['id']), '${b['name']}')]),
      FieldSpec('starts', 'Statement from', type: FieldType.date, required: true, value: dayOfMs(DateTime(now.year, now.month - 1, 1))),
      FieldSpec('ends', 'to', type: FieldType.date, required: true, value: dayOfMs(DateTime(now.year, now.month, 0))),
      const FieldSpec('opening', 'Opening balance on the statement', type: FieldType.text, required: true, hint: 'Use a minus if it is overdrawn'),
      const FieldSpec('closing', 'Closing balance on the statement', type: FieldType.text, required: true),
    ],
    onSubmit: (v) async {
      int? signed(String? t) {
        final x = (t ?? '').trim();
        final neg = x.startsWith('-');
        final c = centsFrom(neg ? x.substring(1) : x);
        return c == null ? null : (neg ? -c : c);
      }

      final opening = signed(v.text('opening')), closing = signed(v.text('closing'));
      if (opening == null || closing == null) throw ApiError(0, 'bad_args', 'Type the balances as numbers, such as 125000.50.');
      final id = newId();
      s.sync.act('recons', 'start', ReconsStart(id: id, bank: bytesOf(v.text('bank')!), starts: Int64(v.ms('starts')!), ends: Int64(v.ms('ends')!), opening: Int64(opening), closing: Int64(closing)), what: 'Started a reconciliation', local: (l) => l.put('recons', {'id': id, 'bank': bytesOf(v.text('bank')!), 'starts': v.ms('starts'), 'ends': v.ms('ends'), 'opening': opening, 'closing': closing, 'status': 0, 'staff': s.meBytes, 'created': _now()}));
    },
  );
  if (ok) done('Started. Add the statement\'s lines.', offline: !s.sync.online);
}

class ReconList extends StatelessWidget {
  const ReconList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'recons', 'bankaccts'},
      query: (db, s) => db.select('SELECT r.*, b.name AS bname FROM recons r JOIN bankaccts b ON b.id = r.bank ORDER BY r.status, r.ends DESC'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Reconciling means checking that the school\'s books agree with the bank\'s statement. Each line of the statement is matched to an entry in the books; what is left over shows a mistake or a charge not yet recorded. It is done when the difference is zero.'),
        FinList(
          id: 'fin-recons',
          what: 'reconciliations',
          rows: rows,
          text: (r) => '${r['bname']}',
          specs: const [FilterSpec('state', 'State', [('0', 'Open'), ('1', 'Finished')])],
          match: (r, f) => f['state'] == null || '${r['status']}' == f['state'],
          empty: const EmptyPage(icon: Icons.fact_check_outlined, title: 'Nothing reconciled yet', body: 'Start with an account and the statement of a month.'),
          item: (context, r) => Item(icon: Icons.fact_check_outlined, tint: r['status'] == 1 ? Tint.teal : Tint.amber, title: '${r['bname']} · ${dayText(r['starts'] as int?)} to ${dayText(r['ends'] as int?)}', meta: r['status'] == 1 ? 'Finished ${when(r['finished'] as int?)}' : 'Open', right: s.cash(r['closing'] as int?), chevron: true, onTap: () => go(context, ReconPage(id: hexOf(r['id'])))),
        ),
      ]),
    );
  }
}

class ReconPage extends StatefulWidget {
  const ReconPage({super.key, required this.id});
  final String id;
  @override
  State<ReconPage> createState() => _ReconPageState();
}

class _ReconPageState extends State<ReconPage> {
  int _tick = 0;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'recons', 'bankaccts'},
      query: (db, s) => db.first('SELECT r.*, b.name AS bname FROM recons r JOIN bankaccts b ON b.id = r.bank WHERE r.id = ?', [bytesOf(widget.id)]),
      builder: (context, r) {
        if (r == null) return const DrillPage(title: 'Reconciliation', children: [Note('This reconciliation is not here.')]);
        final open = r['status'] == 0;
        return DrillPage(
          title: '${r['bname']}',
          subtitle: 'Reconcile · ${dayText(r['starts'] as int?)} to ${dayText(r['ends'] as int?)}',
          actions: [
            if (open && a.anywhere('recons', 'discard')) tipButton('Discard', Icons.delete_outline, () async {
              if (!await sure(context, title: 'Discard this reconciliation?', body: 'The statement lines and the matches are removed. Bank charges already added stay in the books.', yes: 'Discard', danger: true)) return;
              s.sync.act('recons', 'discard', ReconsDiscard(id: r['id'] as List<int>), what: 'Discarded the reconciliation', local: (l) => l.remove('recons', {'id': r['id']}));
              if (context.mounted) Navigator.of(context).pop();
            }, danger: true),
          ],
          children: [
            BooksView(
              what: 'recon',
              live: true,
              query: {'id': widget.id, 't': _tick},
              refresh: _tick,
              builder: (context, d) {
                final lines = asRows(d['lines']), entries = asRows(d['entries']);
                final diff = asInt(d['difference']), openLines = asInt(d['unmatchedLines']);
                Future<void> after() async => setState(() => _tick++);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Figures(children: [
                    Figure(label: 'Statement opening', value: c(r['opening'] as int?)),
                    Figure(label: 'Statement closing', value: c(r['closing'] as int?)),
                    Figure(label: 'Matched', value: c(asInt(d['matched']))),
                    Figure(label: 'Difference', value: c(diff), tint: diff == 0 && openLines == 0 ? Tint.teal : Tint.red, hint: diff == 0 ? (openLines == 0 ? 'Ready to finish' : '$openLines lines to match') : 'Must be zero to finish'),
                  ]),
                  const SizedBox(height: 12),
                  if (open)
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if (a.anywhere('recons', 'import')) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.upload_file_outlined, size: 18), label: const Text('Add lines from a file'), onPressed: () async { await importStatement(context, r); await after(); }),
                      if (a.anywhere('recons', 'import')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.add, size: 18), label: const Text('Add a line'), onPressed: () async { await addLine(context, r); await after(); }),
                      if (lines.any((l) => asInt(l['status']) == 0 && l['suggestion'] != null) && a.anywhere('recon_lines', 'tick')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.done_all, size: 18), label: const Text('Accept the suggested matches'), onPressed: () async {
                        final list = [for (final l in lines) if (asInt(l['status']) == 0 && l['suggestion'] != null) l];
                        if (!await sure(context, title: 'Match ${list.length} lines?', body: 'Each line is matched to the entry of the same amount that was suggested.', yes: 'Match')) return;
                        for (final l in list) {
                          final sg = (l['suggestion'] as Map).cast<String, Object?>();
                          s.sync.act('recon_lines', 'tick', ReconLinesTick(id: bytesOf('${l['id']}'), journal: bytesOf('${sg['journal']}'), position: Int64(asInt(sg['position']))), what: 'Matched a statement line');
                        }
                        await Future<void>.delayed(const Duration(milliseconds: 700));
                        await after();
                      }),
                      if (diff == 0 && openLines == 0 && lines.isNotEmpty && a.anywhere('recons', 'finish')) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46), backgroundColor: Ex.tealInk), icon: const Icon(Icons.check, size: 18), label: const Text('Finish'), onPressed: () async {
                        if (!await sure(context, title: 'Finish this reconciliation?', body: '${r['bname']} agrees with the statement: the difference is zero. It is kept and can be printed.', yes: 'Finish')) return;
                        s.sync.act('recons', 'finish', ReconsFinish(id: r['id'] as List<int>), what: 'Finished the reconciliation of ${r['bname']}', local: (l) => l.put('recons', {...r, 'status': 1, 'finished': _now()}));
                        done('Finished.', offline: !s.sync.online);
                      }),
                    ]),
                  if (!open)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)),
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: const Text('Print or save'),
                      onPressed: () async {
                        final head = await letterhead(context);
                        final bytes = await tablePdf(head: head, title: 'Bank reconciliation: ${r['bname']}', subtitle: '${dayText(r['starts'] as int?)} to ${dayText(r['ends'] as int?)}. Finished ${when(r['finished'] as int?)}', notes: ['Statement opening ${c(r['opening'] as int?)}, closing ${c(r['closing'] as int?)}. Difference ${c(diff)}.'], heads: const ['Line', 'Amount', 'Matched'], rows: [for (final l in lines) ['${dayText(asInt(l['day']))} ${l['text']}${l['reference'] != null ? ' (${l['reference']})' : ''}', c(asInt(l['amount'])), asInt(l['status']) == 2 ? 'Bank charge added' : 'Matched']], sums: ['Total of the statement lines', c(asInt(d['statement'])), '']);
                        if (context.mounted) await saveFile(context, title: 'Save the reconciliation', name: 'reconciliation-${r['bname']}.pdf', bytes: bytes, said: 'Saved as a PDF.');
                      },
                    ),
                  const SizedBox(height: 12),
                  if (lines.isEmpty) const Note('No lines yet. Add the lines of the statement from a file, or one by one.') else
                    Group(title: 'Statement lines', top: 6, children: [
                      for (final l in lines)
                        Item(
                          icon: asInt(l['status']) == 0 ? Icons.radio_button_unchecked : Icons.check_circle_outline,
                          tint: asInt(l['status']) == 0 ? Tint.amber : Tint.teal,
                          title: '${l['text']}',
                          meta: '${dayText(asInt(l['day']))}${l['reference'] != null ? ' · ${l['reference']}' : ''}${asInt(l['status']) == 2 ? ' · bank charge added' : asInt(l['status']) == 1 ? ' · matched' : l['suggestion'] != null ? ' · a match is suggested' : ''}',
                          right: c(asInt(l['amount'])),
                          rightTint: asInt(l['amount']) < 0 ? Tint.red : Tint.teal,
                          chevron: open,
                          onTap: open ? () async { await lineMenu(context, r, l, entries); await after(); } : null,
                        ),
                    ]),
                  if (open && entries.isNotEmpty)
                    Group(title: 'In the books, not matched yet', top: 18, children: [for (final e in entries.take(60)) Item(icon: Icons.menu_book_outlined, title: '${e['memo']}', meta: '${dayText(asInt(e['day']))} · ${e['number'] == null ? '' : 'journal ${e['number']}'}', right: c(asInt(e['amount'])), rightTint: asInt(e['amount']) < 0 ? Tint.red : Tint.teal, onTap: () => go(context, JournalPage(id: '${e['journal']}')))]),
                ]);
              },
            ),
          ],
        );
      },
    );
  }
}

Future<void> addLine(BuildContext context, Map<String, Object?> r) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Add a statement line',
    submit: 'Add',
    fields: [
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('text', 'Words on the statement', required: true, max: 200),
      const FieldSpec('amount', 'Amount', required: true, hint: 'A minus for money that went out'),
      const FieldSpec('reference', 'Reference', max: 80),
    ],
    onSubmit: (v) async {
      final t = (v.text('amount') ?? '').trim(), neg = t.startsWith('-'), cents = centsFrom(neg ? t.substring(1) : t);
      if (cents == null || cents == 0) throw ApiError(0, 'bad_args', 'Type the amount as a number.');
      s.sync.act('recons', 'import', ReconsImport(id: r['id'] as List<int>, lines: [ReconsImport_LinesItem(id: newId(), day: Int64(v.ms('day')!), text: v.text('text')!, amount: Int64(neg ? -cents : cents), reference: v.text('reference'))]), what: 'Added a statement line');
    },
  );
}

/// Read the lines of the statement from a CSV or Excel file: the file is chosen, then which column holds what.
Future<void> importStatement(BuildContext context, Map<String, Object?> r) async {
  final picked = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: const ['csv', 'tsv', 'txt', 'xlsx']);
  final f = picked?.files.firstOrNull;
  if (f == null || f.bytes == null || !context.mounted) return;
  try {
    final t = TableFile.read(f.bytes!, f.name);
    await go(context, StatementColumnsPage(file: t, recon: r, name: f.name));
  } on TableFileError catch (e) {
    toast(e.message, bad: true);
  }
}

class StatementColumnsPage extends StatefulWidget {
  const StatementColumnsPage({super.key, required this.file, required this.recon, required this.name});
  final TableFile file;
  final Map<String, Object?> recon;
  final String name;
  @override
  State<StatementColumnsPage> createState() => _StatementColumnsPageState();
}

class _StatementColumnsPageState extends State<StatementColumnsPage> {
  late Map<StatementField, int> _from = guessColumns(widget.file);
  bool _monthFirst = false;

  static const _words = {StatementField.date: 'Date', StatementField.text: 'Description', StatementField.amount: 'Amount (money out is negative)', StatementField.money_in: 'Money in', StatementField.money_out: 'Money out', StatementField.reference: 'Reference'};

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash, t = widget.file;
    final two = !_from.containsKey(StatementField.amount);
    final read = readStatement(t, _from, monthFirst: _monthFirst);
    final fields = [StatementField.date, StatementField.text, if (!two) StatementField.amount else ...[StatementField.money_in, StatementField.money_out], StatementField.reference];
    final ok = _from.containsKey(StatementField.date) && (_from.containsKey(StatementField.amount) || _from.containsKey(StatementField.money_in) || _from.containsKey(StatementField.money_out));
    return Scaffold(
      appBar: AppBar(leadingWidth: 68, leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())), title: Text('Statement lines', style: Ex.heading(size: 17))),
      body: SectionPage(children: [
        Text('${widget.name}: ${t.rows.length} rows. Say which column holds what.', style: Ex.text(size: 14, color: kMuted, height: 1.4)),
        const SizedBox(height: 12),
        switchRow(icon: Icons.swap_horiz, title: 'Money in and money out are separate columns', value: two, onChanged: (v) => setState(() {
          if (v) {
            _from.remove(StatementField.amount);
          } else {
            _from.remove(StatementField.money_in);
            _from.remove(StatementField.money_out);
          }
        })),
        switchRow(icon: Icons.calendar_today_outlined, title: 'Dates are month first (03/14/2026)', meta: 'Otherwise day first (14/03/2026)', value: _monthFirst, onChanged: (v) => setState(() => _monthFirst = v)),
        const SizedBox(height: 12),
        for (final f in fields)
          Field(
            label: _words[f]!,
            hint: _from[f] == null ? null : 'For example: ${t.sample(_from[f]!)}',
            child: DropdownButtonFormField<int?>(
              initialValue: _from[f],
              isExpanded: true,
              decoration: box(),
              items: [const DropdownMenuItem(value: null, child: Text('Not in the file')), for (var i = 0; i < t.width; i++) DropdownMenuItem(value: i, child: Text(t.columns[i], overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => v == null ? _from.remove(f) : _from[f] = v),
            ),
          ),
        const Divider(height: 28),
        Text('${read.lines.length} lines can be read${read.skipped > 0 ? ', ${read.skipped} cannot' : ''}. In ${c(read.lines.where((l) => l.cents > 0).fold<int>(0, (a, l) => a + l.cents))}, out ${c(read.lines.where((l) => l.cents < 0).fold<int>(0, (a, l) => a - l.cents))}.', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
        for (final w in read.why) Text(w, style: Ex.text(size: 12.5, color: Ex.redInk)),
        const SizedBox(height: 6),
        for (final l in read.lines.take(5)) Text('${dayText(l.day)} · ${l.text} · ${c(l.cents)}', style: Ex.text(size: 12.5, color: kMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
        SheetButtons(
          primary: 'Add ${read.lines.length} lines',
          onPrimary: !ok || read.lines.isEmpty
              ? null
              : () async {
                  final id = widget.recon['id'] as List<int>;
                  for (var i = 0; i < read.lines.length; i += 500) {
                    final part = read.lines.skip(i).take(500).toList();
                    s.sync.act('recons', 'import', ReconsImport(id: id, lines: [for (final l in part) ReconsImport_LinesItem(id: newId(), day: Int64(l.day), text: l.text, amount: Int64(l.cents), reference: l.reference)]), what: 'Added ${part.length} statement lines');
                  }
                  if (context.mounted) Navigator.of(context).pop();
                  done('${read.lines.length} lines added.', offline: !s.sync.online);
                },
        ),
      ]),
    );
  }
}

/// What can be done with one statement line: match it to an entry, add a bank charge, take it away, or undo its match.
Future<void> lineMenu(BuildContext context, Map<String, Object?> r, Map<String, Object?> l, List<Map<String, Object?>> entries) async {
  final s = School.of(context), a = s.access, c = s.cash;
  final status = asInt(l['status']), amount = asInt(l['amount']);
  final same = [for (final e in entries) if (asInt(e['amount']) == amount) e];
  final sg = l['suggestion'] == null ? null : (l['suggestion'] as Map).cast<String, Object?>();
  await sheet<void>(
    context,
    title: '${l['text']}',
    builder: (b) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Line('Date', dayText(asInt(l['day']))),
      Line('Amount', c(amount)),
      if (l['reference'] != null) Line('Reference', '${l['reference']}'),
      if (status == 0 && sg != null && a.anywhere('recon_lines', 'tick')) SheetButtons(primary: 'Match the suggested entry', onPrimary: () { Navigator.of(b).pop(); s.sync.act('recon_lines', 'tick', ReconLinesTick(id: bytesOf('${l['id']}'), journal: bytesOf('${sg['journal']}'), position: Int64(asInt(sg['position']))), what: 'Matched a statement line'); }),
      if (status == 0 && a.anywhere('recon_lines', 'tick'))
        for (final e in same.where((e) => sg == null || '${e['journal']}' != '${sg['journal']}').take(5))
          Padding(padding: const EdgeInsets.only(top: 8), child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: () { Navigator.of(b).pop(); s.sync.act('recon_lines', 'tick', ReconLinesTick(id: bytesOf('${l['id']}'), journal: bytesOf('${e['journal']}'), position: Int64(asInt(e['position']))), what: 'Matched a statement line'); }, child: Text('Match: ${e['memo']} (${dayText(asInt(e['day']))})', overflow: TextOverflow.ellipsis))),
      if (status == 0 && same.isEmpty) const Padding(padding: EdgeInsets.only(top: 10), child: Note('Nothing in the books has this amount. If it is a charge by the bank, add it.', tint: Tint.muted)),
      if (status == 0 && amount < 0 && a.anywhere('recon_lines', 'charge')) Padding(padding: const EdgeInsets.only(top: 8), child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), icon: const Icon(Icons.add, size: 18), label: const Text('Add as a bank charge'), onPressed: () async {
        if (!await sure(b, title: 'Add a bank charge?', body: 'Record ${c(-amount)} as a bank charge paid from ${r['bname']}, and match it to this line.', yes: 'Add')) return;
        s.sync.act('recon_lines', 'charge', ReconLinesCharge(id: bytesOf('${l['id']}'), expense: newId()), what: 'Added a bank charge of ${c(-amount)}');
        if (b.mounted) Navigator.of(b).pop();
      })),
      if (status == 1 && a.anywhere('recon_lines', 'untick')) SheetButtons(primary: 'Undo the match', onPrimary: () { Navigator.of(b).pop(); s.sync.act('recon_lines', 'untick', ReconLinesUntick(id: bytesOf('${l['id']}')), what: 'Undid a match'); }),
      if (status == 0 && a.anywhere('recon_lines', 'remove')) Padding(padding: const EdgeInsets.only(top: 8), child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: Ex.redInk), onPressed: () { Navigator.of(b).pop(); s.sync.act('recon_lines', 'remove', ReconLinesRemove(id: bytesOf('${l['id']}')), what: 'Removed a statement line'); }, child: const Text('Take this line out'))),
    ]),
  );
  await Future<void>.delayed(const Duration(milliseconds: 600));
}

// Finance > Accounting: the chart of accounts (a sensible starting one for a school; used accounts are closed, never deleted), the ledger of each account
// with opening, movement and closing balance, journals (those made from money events open what they came from; those made by hand are balanced, say why,
// and wait for a second person), the trial balance at any date, and what is owed to suppliers and by students by age.
// Accounting words are explained in one short line where they first show.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'expense_page.dart';
import 'fees_edit.dart' show openStudentFees;
import 'fin_buy.dart' show openSupplierInvoice, openSupplierPage;
import 'fin_dashboard.dart' show defaultPeriod;
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'fin_payments.dart' show openPayment;
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;
const accountTypes = ['Asset', 'Liability', 'Equity', 'Income', 'Expense'];
const typeWords = ['What the school has', 'What the school owes', 'What belongs to the school', 'Money taken in', 'Money spent'];

class FinAccounting extends StatelessWidget {
  const FinAccounting({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<int>(
      tables: const {'accounts'},
      query: (db, s) => (db.value('SELECT count(*) FROM accounts') as int?) ?? 0,
      builder: (context, _) => Subs(
        start: start,
        items: const [('chart', 'Chart'), ('ledger', 'Ledger'), ('journals', 'Journals'), ('trial', 'Trial'), ('receivable', 'Receivable'), ('payable', 'Payable')],
        top: (context, key) => ActionBar(actions: [
          if (key == 'chart') ('Add an account', Icons.add, a.anywhere('accounts', 'add') ? () => openAccount(context) : null, true),
          if (key == 'journals') ...[
            ('Make a journal', Icons.add, a.anywhere('journals', 'manual') ? () => go(context, const JournalEditor()) : null, true),
            ('Opening balances', Icons.account_balance_outlined, a.anywhere('journals', 'opening') ? () => go(context, const JournalEditor(opening: true)) : null, false),
          ],
        ]),
        build: (context, key) => switch (key) {
          'ledger' => const LedgerTab(),
          'journals' => const JournalsTab(),
          'trial' => const TrialTab(),
          'receivable' => const AgingTab(kind: 'receivable'),
          'payable' => const AgingTab(kind: 'payable'),
          _ => const ChartTab(),
        },
      ),
    );
  }
}

// ---- the chart ----

Future<void> openAccount(BuildContext context, {Map<String, Object?>? account}) async {
  final s = School.of(context);
  final parents = s.db.select('SELECT id, code, name FROM accounts WHERE parent IS NULL OR code LIKE ? ORDER BY code', ['%000']);
  final ok = await openForm(
    context,
    title: account == null ? 'Add an account' : 'Change the account',
    intro: 'An account is a place in the books where one kind of money is counted: a bank, a kind of income, a kind of spending. The code puts it in order.',
    submit: account == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('code', 'Code', required: true, max: 12, value: account?['code'], hint: 'Letters and digits, such as 5120'),
      FieldSpec('name', 'Name', required: true, max: 80, value: account?['name']),
      if (account == null) FieldSpec('type', 'What kind', type: FieldType.select, required: true, value: '4', options: [for (var i = 0; i < accountTypes.length; i++) ('$i', '${accountTypes[i]}: ${typeWords[i]}')]),
      FieldSpec('parent', 'Under', type: FieldType.select, value: account?['parent'] == null ? '' : hexOf(account!['parent']), options: [('', 'Nothing'), for (final p in parents) (hexOf(p['id']), '${p['code']} ${p['name']}')]),
    ],
    onSubmit: (v) async {
      final parent = v.text('parent');
      if (account == null) {
        final id = newId();
        s.sync.act('accounts', 'add', AccountsAdd(id: id, code: v.text('code')!, name: v.text('name')!, type: Int64(int.parse(v.text('type') ?? '4')), parent: parent == null ? null : bytesOf(parent)), what: 'Added the account ${v.text('name')}', local: (l) => l.put('accounts', {'id': id, 'code': v.text('code'), 'name': v.text('name'), 'type': int.parse(v.text('type') ?? '4'), 'parent': parent == null ? null : bytesOf(parent), 'closed': 0, 'builtin': 0, 'created': _now()}));
      } else {
        s.sync.act('accounts', 'edit', AccountsEdit(id: account['id'] as List<int>, code: v.text('code')!, name: v.text('name')!, parent: parent == null ? null : bytesOf(parent)), what: 'Changed the account ${v.text('name')}');
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class ChartTab extends StatelessWidget {
  const ChartTab({super.key});
  @override
  Widget build(BuildContext context) {
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'accounts'},
      query: (db, s) => db.select('SELECT * FROM accounts ORDER BY code'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('The chart of accounts is the list of places the books count money in. An account that has been used is closed when it is not needed, never deleted.'),
        FinList(
          id: 'fin-chart',
          what: 'accounts',
          rows: rows,
          text: (a) => '${a['code']} ${a['name']}',
          specs: [FilterSpec('type', 'Kind', [for (var i = 0; i < accountTypes.length; i++) ('$i', accountTypes[i])]), const FilterSpec('state', 'State', [('open', 'Open'), ('closed', 'Closed')])],
          match: (a, f) => (f['type'] == null || '${a['type']}' == f['type']) && (f['state'] == null || (f['state'] == 'closed') == (a['closed'] == 1)),
          page: 200,
          item: (context, a) => Item(
            icon: Icons.account_tree_outlined,
            tint: a['closed'] == 1 ? Tint.muted : [Tint.ink, Tint.amber, Tint.muted, Tint.teal, Tint.red][((a['type'] as int?) ?? 0).clamp(0, 4)],
            title: '${a['code']} ${a['name']}',
            meta: '${accountTypes[((a['type'] as int?) ?? 0).clamp(0, 4)]}${a['closed'] == 1 ? ' · closed' : ''}',
            chevron: true,
            onTap: () => go(context, AccountPage(id: hexOf(a['id']))),
          ),
        ),
      ]),
    );
  }
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'accounts', 'mapping'},
      query: (db, s) => db.first('SELECT * FROM accounts WHERE id = ?', [bytesOf(id)]),
      builder: (context, acc) {
        if (acc == null) return const DrillPage(title: 'Account', children: [Note('This account is not here.')]);
        final closed = acc['closed'] == 1, kept = const {'receivable', 'payable', 'fund', 'suspense', 'unallocated', 'salaries', 'advances', 'waivers', 'cash', 'bank', 'mpesa', 'petty'}.contains(acc['tag']);
        return DrillPage(
          title: '${acc['code']} ${acc['name']}',
          subtitle: accountTypes[((acc['type'] as int?) ?? 0).clamp(0, 4)],
          actions: [
            if (a.anywhere('accounts', 'edit')) tipButton('Change', Icons.edit_outlined, () => openAccount(context, account: acc)),
            if (!kept && a.anywhere('accounts', closed ? 'reopen' : 'close'))
              tipButton(closed ? 'Open again' : 'Close', closed ? LucideIcons.lockOpen : Icons.lock_outline, () async {
                if (!closed && !await sure(context, title: 'Close ${acc['name']}?', body: 'A closed account takes no new entries. Its past entries stay. An account with a balance cannot be closed.', yes: 'Close', danger: true)) return;
                s.sync.act('accounts', closed ? 'reopen' : 'close', closed ? AccountsReopen(id: acc['id'] as List<int>) : AccountsClose(id: acc['id'] as List<int>), what: closed ? 'Opened ${acc['name']} again' : 'Closed ${acc['name']}', local: (l) => l.put('accounts', {...acc, 'closed': closed ? 0 : 1}));
              }),
          ],
          children: [
            if (kept) const Note('The books lean on this account, so it stays open.', tint: Tint.muted),
            LedgerOf(account: id, period: defaultPeriod(s.db)),
          ],
        );
      },
    );
  }
}

// ---- the ledger of an account ----

class LedgerTab extends StatefulWidget {
  const LedgerTab({super.key});
  @override
  State<LedgerTab> createState() => _LedgerTabState();
}

class _LedgerTabState extends State<LedgerTab> {
  String? _account;
  Period? _period;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final accounts = s.db.select('SELECT id, code, name FROM accounts ORDER BY code');
    final period = _period ??= defaultPeriod(s.db);
    final account = _account ?? (accounts.isEmpty ? null : hexOf((accounts.firstWhere((a) => a['code'] == '1010', orElse: () => accounts.first))['id']));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('The ledger of an account lists every entry in it, with the balance after each. Opening is what it held at the start of the period.'),
      Field(
        label: 'Account',
        child: DropdownButtonFormField<String>(
          initialValue: account,
          isExpanded: true,
          decoration: box(),
          items: [for (final a in accounts) DropdownMenuItem(value: hexOf(a['id']), child: Text('${a['code']} ${a['name']}', overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() => _account = v),
        ),
      ),
      PeriodBar(value: period, onChanged: (p) => setState(() => _period = p)),
      const SizedBox(height: 12),
      if (account != null) LedgerOf(key: ValueKey('$account${period.from}${period.to}'), account: account, period: period),
    ]);
  }
}

/// An account's entries in parts: the first page, then more on request, so a long ledger is never all on the phone.
class LedgerOf extends StatefulWidget {
  const LedgerOf({super.key, required this.account, required this.period, this.party});
  final String account;
  final Period period;
  final String? party;
  @override
  State<LedgerOf> createState() => _LedgerOfState();
}

class _LedgerOfState extends State<LedgerOf> {
  final _rows = <Map<String, Object?>>[];
  Map<String, Object?>? _head;
  String? _next, _error;
  bool _loading = false;

  /// When the rows shown were read, while they are those kept on this device; null once they were read now.
  int? _keptAt;

  Map<String, Object?> get _first => {'account': widget.account, 'from': widget.period.from, 'to': widget.period.to, 'limit': 100, if (widget.party != null) 'party': widget.party};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final k = Books.kept(School.of(context).db, 'ledger', _first);
      if (k != null) {
        setState(() {
          _head = k.data;
          _rows.addAll(asRows(k.data['rows']));
          _keptAt = k.at;
        });
      }
      _more();
    });
  }

  Future<void> _more() async {
    if (_loading) return;
    final s = School.of(context);
    setState(() => _loading = true);
    try {
      final first = _next == null;
      final d = await Books.get(s.id, 'ledger', {..._first, if (!first) 'cursor': _next}, first ? s.db : null);
      if (!mounted) return;
      setState(() {
        if (first) {
          _head = d;
          _rows.clear();
          _keptAt = null;
        }
        _rows.addAll(asRows(d['rows']));
        _next = d['next'] as String?;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => (_error = errorText(e), _loading = false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash;
    final h = _head;
    if (h == null) return _error != null ? Note(_error!, tint: Tint.amber) : const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
    final acc = (h['account'] as Map).cast<String, Object?>(), natural = asInt(acc['type']) == 0 || asInt(acc['type']) == 4;
    int nat(int v) => natural ? v : -v;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_keptAt != null && _error != null) KeptNote(at: _keptAt!, error: _error),
      Figures(children: [
        Figure(label: 'Opening', value: c(nat(asInt(h['opening'])))),
        Figure(label: 'Debits', value: c(asInt(h['debit']))),
        Figure(label: 'Credits', value: c(asInt(h['credit']))),
        Figure(label: 'Closing', value: c(nat(asInt(h['closing']))), tint: Tint.teal),
      ]),
      const SizedBox(height: 12),
      if (_rows.isEmpty)
        const Note('Nothing was entered in this account in this period.')
      else
        FinTable(
          heads: const ['Entry', 'Debit', 'Credit', 'Balance'],
          wide: const [1, 2, 3],
          rows: [for (final r in _rows) ['${dayText(asInt(r['day']))} · ${r['number'] == null ? '' : 'J${r['number']}'}\n${r['memo']}${(r['partyName'] as String?)?.isNotEmpty == true ? ' (${r['partyName']})' : ''}', asInt(r['debit']) == 0 ? '' : c(asInt(r['debit'])), asInt(r['credit']) == 0 ? '' : c(asInt(r['credit'])), c(nat(asInt(r['balance'])))]],
          onTap: (i) => go(context, JournalPage(id: '${_rows[i]['journal']}')),
        ),
      if (_next != null) Padding(padding: const EdgeInsets.only(top: 10), child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: _loading ? null : _more, child: Text(_loading ? 'Loading' : 'Show more entries'))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Note(_error!, tint: Tint.amber)),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)),
          icon: const Icon(Icons.download_outlined, size: 18),
          label: const Text('Save as PDF'),
          onPressed: () async {
            final head = await letterhead(context);
            final bytes = await tablePdf(head: head, title: '${acc['code']} ${acc['name']}', subtitle: '${dayText(widget.period.from)} to ${dayText(widget.period.to)}. Opening ${c(nat(asInt(h['opening'])))}, closing ${c(nat(asInt(h['closing'])))}', heads: const ['Entry', 'Debit', 'Credit', 'Balance'], rows: [for (final r in _rows) ['${dayText(asInt(r['day']))} ${r['memo']}', asInt(r['debit']) == 0 ? '' : c(asInt(r['debit'])), asInt(r['credit']) == 0 ? '' : c(asInt(r['credit'])), c(nat(asInt(r['balance'])))]], sums: ['Movement', c(asInt(h['debit'])), c(asInt(h['credit'])), c(nat(asInt(h['closing'])))], footer: [if (_next != null) 'Only the first ${_rows.length} entries are in this file.']);
            if (context.mounted) await saveFile(context, title: 'Save the ledger', name: 'ledger-${acc['code']}.pdf', bytes: bytes, said: 'Saved as a PDF.');
          },
        ),
      ),
    ]);
  }
}

// ---- journals ----

const journalKinds = ['From a money event', 'By hand', 'Reversal', 'Opening balances', 'Year end', 'Correction'];

class JournalsTab extends StatefulWidget {
  const JournalsTab({super.key});
  @override
  State<JournalsTab> createState() => _JournalsTabState();
}

class _JournalsTabState extends State<JournalsTab> {
  final _rows = <Map<String, Object?>>[];
  String? _next, _error;
  bool _loading = false, _waiting = false, _done = false;
  String _q = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _more(reset: true));
  }

  /// When the rows shown were read, while they are those kept on this device; null once they were read now.
  int? _keptAt;
  int _gen = 0;

  Future<void> _more({bool reset = false}) async {
    if (_loading && !reset) return;
    final s = School.of(context), gen = reset ? ++_gen : _gen;
    final ask = {'status': _waiting ? 0 : 1, 'limit': 50, if (_q.isNotEmpty) 'q': _q};
    setState(() {
      _loading = true;
      if (!reset) return;
      _rows.clear();
      _next = null;
      _done = false;
      _error = null;
      _keptAt = null;
      final k = _q.isEmpty ? Books.kept(s.db, 'journals', ask) : null;
      if (k != null) {
        _rows.addAll(asRows(k.data['journals']));
        _keptAt = k.at;
      }
    });
    try {
      final first = _next == null;
      final d = await Books.get(s.id, 'journals', {...ask, if (!first) 'cursor': _next}, first && _q.isEmpty ? s.db : null);
      if (!mounted || gen != _gen) return;
      setState(() {
        if (first) _rows.clear();
        _rows.addAll(asRows(d['journals']));
        _next = d['next'] as String?;
        _done = _next == null;
        _error = null;
        _keptAt = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted && gen == _gen) setState(() => (_error = errorText(e), _loading = false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('A journal is one entry in the books: money out of some accounts and into others, always the same amount each way. Entries made from payments, invoices and expenses open what they came from. One made by hand needs a reason and a second person to approve it.'),
      Row(children: [
        Expanded(child: TextField(decoration: box(hint: 'Search the words of an entry').copyWith(prefixIcon: const Icon(Icons.search)), onChanged: (v) => (_q = v, _more(reset: true)))),
      ]),
      const SizedBox(height: 10),
      Segments<bool>(items: const [(false, 'Posted'), (true, 'Waiting')], value: _waiting, onChanged: (v) { _waiting = v; _more(reset: true); }),
      const SizedBox(height: 10),
      if (_error != null) _keptAt == null ? Note(_error!, tint: Tint.amber) : KeptNote(at: _keptAt!, error: _error),
      if (_rows.isEmpty && !_loading && _error == null) Note(_waiting ? 'No journals wait for approval.' : 'No journals yet.'),
      if (_rows.isNotEmpty)
        Group(title: _waiting ? 'Waiting for a second person' : 'Journals', top: 4, children: [
          for (final j in _rows)
            Item(
              icon: Icons.menu_book_outlined,
              tint: j['status'] == 0 ? Tint.amber : Tint.ink,
              title: '${j['number'] == null ? 'Waiting' : 'J${j['number']}'} · ${j['memo']}',
              meta: '${dayText(asInt(j['day']))} · ${journalKinds[asInt(j['kind']).clamp(0, 5)]}${(j['staffName'] as String?)?.isNotEmpty == true ? ' · ${j['staffName']}' : ''}',
              right: s.cash(asInt(j['total'])),
              chevron: true,
              onTap: () => go(context, JournalPage(id: '${j['id']}')),
            ),
        ]),
      if (_next != null) Padding(padding: const EdgeInsets.only(top: 10), child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: _loading ? null : () => _more(), child: Text(_loading ? 'Loading' : 'Show more'))),
      if (_loading && _rows.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
      if (_done && _rows.isNotEmpty) const SizedBox(height: 4),
    ]);
  }
}

/// Opens what a journal came from: the invoice, payment, expense ...
void openSource(BuildContext context, String? source, String? ref) {
  if (source == null || ref == null) return;
  final s = School.of(context);
  switch (source.split(':').first) {
    case 'payment':
      openPayment(context, ref);
    case 'expense':
      go(context, ExpensePage(id: ref));
    case 'invoice' || 'waiver':
      final st = s.db.first('SELECT student FROM invoices WHERE id = ?', [bytesOf(ref)])?['student'];
      if (st != null) openStudentFees(context, hexOf(st));
    case 'sinvoice':
      openSupplierInvoice(context, ref);
    case 'spay':
      final inv = s.db.first('SELECT invoice FROM spays WHERE id = ?', [bytesOf(ref)])?['invoice'];
      if (inv != null) openSupplierInvoice(context, hexOf(inv));
    case 'unmatched':
      s.openSection('finance.payments.unmatched');
    case 'refund':
      s.openSection('finance.payments.refunds');
    case 'slip':
      s.openSection('finance.payroll');
    case 'move':
      s.openSection('finance.bank.transfers');
    case 'remit':
      s.openSection('finance.payroll.statutory');
  }
}

class JournalPage extends StatelessWidget {
  const JournalPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return DrillPage(
      title: 'Journal',
      children: [
        BooksView(
          what: 'journal',
          query: {'id': id},
          builder: (context, d) {
            final j = (d['journal'] as Map).cast<String, Object?>(), lines = asRows(d['lines']);
            final waiting = asInt(j['status']) == 0, kind = asInt(j['kind']), posted = asInt(j['status']) == 1;
            final reversed = j['reversedBy'] != null;
            final mine = j['staff'] != null && hexOf(j['staff']) == a.me, relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) == 1;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Item(icon: Icons.menu_book_outlined, title: '${j['number'] == null ? 'Waiting for approval' : 'Journal ${j['number']}'} · ${j['memo']}', meta: '${dayText(asInt(j['day']))} · ${journalKinds[kind.clamp(0, 5)]}'),
              if (reversed) const Padding(padding: EdgeInsets.only(top: 8), child: Note('This journal was reversed by another.', tint: Tint.amber)),
              if ((j['reason'] as String?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 8), child: Line('Why', '${j['reason']}')),
              if ((j['staffName'] as String?)?.isNotEmpty == true) Line('Made by', '${j['staffName']}'),
              if ((j['approverName'] as String?)?.isNotEmpty == true) Line('Approved by', '${j['approverName']}'),
              const SizedBox(height: 10),
              FinTable(heads: const ['Account', 'Debit', 'Credit'], wide: const [1, 2], rows: [for (final l in lines) ['${l['code']} ${l['accountName']}${(l['partyName'] as String?)?.isNotEmpty == true ? '\n${l['partyName']}' : ''}${(l['departmentName'] as String?)?.isNotEmpty == true ? ' · ${l['departmentName']}' : ''}', asInt(l['debit']) == 0 ? '' : c(asInt(l['debit'])), asInt(l['credit']) == 0 ? '' : c(asInt(l['credit']))]], sums: ['Totals', c(asInt(d['debit'])), c(asInt(d['credit']))]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (j['source'] != null) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Open what it came from'), onPressed: () => openSource(context, '${j['source']}', j['ref'] == null ? null : '${j['ref']}')),
                if (waiting && a.anywhere('journals', 'approve') && (!mine || relaxed)) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.check, size: 18), label: const Text('Approve'), onPressed: () async {
                  if (!await sure(context, title: 'Approve this journal?', body: '${j['memo']}: ${c(asInt(d['debit']))} out of some accounts and into others. It is then in the books and cannot be changed, only reversed.', yes: 'Approve')) return;
                  s.sync.act('journals', 'approve', JournalsApprove(id: bytesOf(id)), what: 'Approved the journal ${j['memo']}');
                  if (context.mounted) Navigator.of(context).pop();
                  done('Approved.', offline: !s.sync.online);
                }),
                if (waiting && a.anywhere('journals', 'refuse') && (!mine || relaxed)) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46), foregroundColor: Ex.redInk), icon: const Icon(Icons.close, size: 18), label: const Text('Refuse'), onPressed: () async {
                  final ok = await openForm(context, title: 'Refuse the journal', submit: 'Refuse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async => s.sync.act('journals', 'refuse', JournalsRefuse(id: bytesOf(id), reason: v.text('reason')!), what: 'Refused the journal ${j['memo']}'));
                  if (ok && context.mounted) Navigator.of(context).pop();
                }),
                if (posted && !reversed && (kind == 1 || kind == 3) && a.anywhere('journals', 'reverse')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46), foregroundColor: Ex.redInk), icon: const Icon(Icons.undo, size: 18), label: const Text('Reverse'), onPressed: () async {
                  final ok = await openForm(context, title: 'Reverse the journal', intro: 'A new journal takes this one back. This one stays, with your reason.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
                    if (!await sure(context, title: 'Reverse journal ${j['number']}?', body: 'Put ${c(asInt(d['debit']))} back the other way: ${j['memo']}.', yes: 'Reverse', danger: true)) throw ApiError(0, 'cancelled', 'Not reversed.');
                    s.sync.act('journals', 'reverse', JournalsReverse(id: bytesOf(id), reversal: newId(), reason: v.text('reason')!), what: 'Reversed the journal ${j['memo']}');
                  });
                  if (ok && context.mounted) Navigator.of(context).pop();
                }),
              ]),
            ]);
          },
        ),
      ],
    );
  }
}

/// Make a journal by hand, or enter the opening balances: lines of account, who (for students and suppliers) and a debit or credit; it must balance.
class JournalEditor extends StatefulWidget {
  const JournalEditor({super.key, this.opening = false});
  final bool opening;
  @override
  State<JournalEditor> createState() => _JournalEditorState();
}

class _EditLine {
  String? account;
  String? party;
  String partyName = '';
  final debit = TextEditingController();
  final credit = TextEditingController();
}

class _JournalEditorState extends State<JournalEditor> {
  final _lines = [_EditLine(), _EditLine()];
  final _memo = TextEditingController(), _reason = TextEditingController();
  int _day = _midnight(_now());
  bool _balance = true;

  int _d(_EditLine l) => centsFrom(l.debit.text) ?? 0;
  int _c(_EditLine l) => centsFrom(l.credit.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash;
    final accounts = s.db.select('SELECT id, code, name, tag FROM accounts WHERE closed = 0 ORDER BY code');
    final debit = _lines.fold<int>(0, (t, l) => t + _d(l)), credit = _lines.fold<int>(0, (t, l) => t + _c(l));
    final diff = debit - credit;
    final filled = [for (final l in _lines) if (l.account != null && (_d(l) > 0 || _c(l) > 0) && !(_d(l) > 0 && _c(l) > 0)) l];
    // What students owe and suppliers are owed is always somebody's.
    final nameless = filled.where((l) => l.party == null && const ['receivable', 'payable'].contains(accounts.where((a) => hexOf(a['id']) == l.account).firstOrNull?['tag'])).isNotEmpty;
    final ready = !nameless && filled.length >= (widget.opening ? 1 : 2) && (widget.opening ? (_balance || diff == 0) : diff == 0 && debit > 0) && (widget.opening || (_memo.text.trim().isNotEmpty && _reason.text.trim().isNotEmpty));
    String? tag(String? id) => accounts.where((a) => hexOf(a['id']) == id).map((a) => a['tag'] as String?).firstOrNull;
    return Scaffold(
      appBar: AppBar(leadingWidth: 68, leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())), title: Text(widget.opening ? 'Opening balances' : 'Make a journal', style: Ex.heading(size: 17))),
      body: SectionPage(children: [
        Explain(widget.opening
            ? 'For a school that starts using these books in the middle of its life. Enter what each account held, what each student owes (an account of "Fees owed by students" with the student) and what is owed to each supplier. It is entered once. What is left over goes to "Opening balances" if you leave that on.'
            : 'Money out of some accounts (credit) and into others (debit), the same amount each way. A debit raises an asset or an expense; a credit raises income, what is owed or what belongs to the school. A second person approves it before it counts.'),
        Field(label: 'Date', child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today_outlined, size: 18), label: Text(dayText(_day)), onPressed: () async {
          final d = await showDatePicker(context: context, initialDate: DateTime.fromMillisecondsSinceEpoch(_day, isUtc: true), firstDate: DateTime(2000), lastDate: DateTime.now());
          if (d != null) setState(() => _day = dayOfMs(d));
        })),
        if (!widget.opening) ...[
          Field(label: 'What it is', child: TextField(controller: _memo, decoration: box(hint: 'A few words'), onChanged: (_) => setState(() {}))),
          Field(label: 'Why it is made by hand', child: TextField(controller: _reason, decoration: box(hint: 'The reason a person will read'), onChanged: (_) => setState(() {}))),
        ],
        for (var i = 0; i < _lines.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kCardBorder)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DropdownButtonFormField<String>(
                initialValue: _lines[i].account,
                isExpanded: true,
                hint: Text('Account ${i + 1}'),
                decoration: box(),
                items: [for (final a in accounts) DropdownMenuItem(value: hexOf(a['id']), child: Text('${a['code']} ${a['name']}', overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setState(() => (_lines[i].account = v, _lines[i].party = null, _lines[i].partyName = '')),
              ),
              if (tag(_lines[i].account) == 'receivable' || tag(_lines[i].account) == 'payable') ...[
                const SizedBox(height: 8),
                PickField(
                  value: _lines[i].partyName.isEmpty ? null : _lines[i].partyName,
                  placeholder: tag(_lines[i].account) == 'receivable' ? 'Which student' : 'Which supplier',
                  icon: Icons.search,
                  onTap: () async {
                    if (tag(_lines[i].account) == 'receivable') {
                      final h = await pickStudent(context);
                      if (h != null) setState(() => (_lines[i].party = h.id, _lines[i].partyName = h.name));
                    } else {
                      final list = s.db.select('SELECT id, name FROM suppliers ORDER BY name');
                      final v = await pickWord(context, title: 'Which supplier', options: [for (final r in list) (hexOf(r['id']), r['name'] as String)]);
                      if (v != null) setState(() => (_lines[i].party = v, _lines[i].partyName = list.firstWhere((r) => hexOf(r['id']) == v)['name'] as String));
                    }
                  },
                ),
              ],
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: _lines[i].debit, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Debit', prefix: s.currency), onChanged: (_) => setState(() {}))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _lines[i].credit, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Credit', prefix: s.currency), onChanged: (_) => setState(() {}))),
              ]),
            ]),
          ),
        Row(children: [
          OutlinedButton.icon(onPressed: () => setState(() => _lines.add(_EditLine())), icon: const Icon(Icons.add, size: 18), label: const Text('Another line'), style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44))),
        ]),
        const SizedBox(height: 10),
        if (widget.opening) switchRow(icon: LucideIcons.scale, title: 'Put what is left over in "Opening balances"', meta: 'So the entry balances', value: _balance, onChanged: (v) => setState(() => _balance = v)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text('Debits ${c(debit)} · Credits ${c(credit)} · ${diff == 0 ? 'balanced' : 'difference ${c(diff.abs())} more in ${diff > 0 ? 'debits' : 'credits'}'}', style: Ex.text(size: 13.5, color: diff == 0 ? Ex.tealInk : (widget.opening && _balance ? kMuted : Ex.redInk), weight: FontWeight.w600)),
        ),
        if (nameless) const Note('Choose the student or the supplier each line is for.', tint: Tint.amber),
        SheetButtons(
          primary: widget.opening ? 'Enter the opening balances' : 'Send for approval',
          onPrimary: !ready
              ? null
              : () async {
                  final id = newId();
                  final list = [for (final l in filled) JournalsManual_LinesItem(account: bytesOf(l.account!), party: l.party == null ? null : bytesOf(l.party!), debit: Int64(_d(l)), credit: Int64(_c(l)))];
                  if (!await sure(context, title: widget.opening ? 'Enter the opening balances?' : 'Send this journal?', body: widget.opening ? 'Enter ${c(debit)} of opening balances dated ${dayText(_day)}. This is done once; a mistake is reversed, then entered again.' : '${_memo.text.trim()}: ${c(debit)} moved between accounts. It waits for someone else to approve it.', yes: widget.opening ? 'Enter' : 'Send', danger: widget.opening)) return;
                  if (widget.opening) {
                    s.sync.act('journals', 'opening', JournalsOpening(id: id, day: Int64(_day), balance: _balance, lines: [for (final l in list) JournalsOpening_LinesItem(account: l.account, party: l.hasParty() ? l.party : null, debit: l.debit, credit: l.credit)]), what: 'Entered the opening balances');
                  } else {
                    s.sync.act('journals', 'manual', JournalsManual(id: id, day: Int64(_day), memo: _memo.text.trim(), reason: _reason.text.trim(), lines: list), what: 'Made the journal ${_memo.text.trim()}');
                  }
                  if (context.mounted) Navigator.of(context).pop();
                  done(widget.opening ? 'Opening balances sent.' : 'Sent for approval.', offline: !s.sync.online);
                },
        ),
      ]),
    );
  }
}

// ---- the trial balance and what is owed ----

class TrialTab extends StatefulWidget {
  const TrialTab({super.key});
  @override
  State<TrialTab> createState() => _TrialTabState();
}

class _TrialTabState extends State<TrialTab> {
  int _on = _midnight(_now());
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('The trial balance lists every account that has money in it, as a debit or a credit. The two totals are always the same: if they were not, something would be wrong.'),
      Field(label: 'On the day', child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today_outlined, size: 18), label: Text(dayText(_on)), onPressed: () async {
        final d = await showDatePicker(context: context, initialDate: DateTime.fromMillisecondsSinceEpoch(_on, isUtc: true), firstDate: DateTime(2000), lastDate: DateTime.now().add(const Duration(days: 366)));
        if (d != null) setState(() => _on = dayOfMs(d));
      })),
      BooksView(
        what: 'trial',
        query: {'on': _on},
        builder: (context, d) {
          final rows = asRows(d['rows']);
          final balanced = d['balanced'] == true;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Note(balanced ? 'Balanced: debits and credits are the same.' : 'NOT balanced: the difference is ${c(asInt(d['difference']).abs())}. Tell Eduxal.', tint: balanced ? Tint.teal : Tint.red),
            const SizedBox(height: 10),
            if (rows.isEmpty) const Note('No entries yet.') else FinTable(heads: const ['Account', 'Debit', 'Credit'], wide: const [1, 2], rows: [for (final r in rows) ['${r['code']} ${r['name']}', asInt(r['debit']) == 0 ? '' : c(asInt(r['debit'])), asInt(r['credit']) == 0 ? '' : c(asInt(r['credit']))]], sums: ['Totals', c(asInt(d['debit'])), c(asInt(d['credit']))], onTap: (i) => go(context, AccountPage(id: '${rows[i]['id']}'))),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Save as PDF'),
                onPressed: () async {
                  final head = await letterhead(context);
                  final bytes = await tablePdf(head: head, title: 'Trial balance', subtitle: 'On ${dayText(_on)}', heads: const ['Account', 'Debit', 'Credit'], rows: [for (final r in rows) ['${r['code']} ${r['name']}', asInt(r['debit']) == 0 ? '' : c(asInt(r['debit'])), asInt(r['credit']) == 0 ? '' : c(asInt(r['credit']))]], sums: ['Totals', c(asInt(d['debit'])), c(asInt(d['credit']))]);
                  if (context.mounted) await saveFile(context, title: 'Save the trial balance', name: 'trial-balance-${dayText(_on)}.pdf', bytes: bytes, said: 'Saved as a PDF.');
                },
              ),
            ),
          ]);
        },
      ),
    ]);
  }
}

/// What students owe (receivable) or the school owes suppliers (payable), by how old it is.
class AgingTab extends StatelessWidget {
  const AgingTab({super.key, required this.kind});
  final String kind;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash, owedToUs = kind == 'receivable';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Explain(owedToUs ? 'Receivable is what students owe the school. The oldest invoices are counted as paid first, so what is left is the newest.' : 'Payable is what the school owes its suppliers: invoices not yet paid. The oldest are counted as paid first.'),
      BooksView(
        what: 'aging',
        query: {'kind': kind},
        builder: (context, d) {
          final rows = asRows(d['rows']).where((r) => asInt(r['total']) > 0).toList();
          final b = (d['buckets'] as List? ?? const [0, 0, 0, 0]).map(asInt).toList();
          if (rows.isEmpty) return Note(owedToUs ? 'No student owes anything.' : 'No supplier is owed anything.');
          return FinTable(
            heads: [owedToUs ? 'Student' : 'Supplier', '0-30', '31-60', '61-90', 'Over 90', 'Total'],
            wide: const [5],
            rows: [for (final r in rows.take(400)) ['${r['name']}', c(asInt(r['b0'])), c(asInt(r['b31'])), c(asInt(r['b61'])), c(asInt(r['b90'])), c(asInt(r['total']))]],
            sums: ['${rows.length} ${owedToUs ? 'students' : 'suppliers'}', c(b[0]), c(b[1]), c(b[2]), c(b[3]), c(asInt(d['total']))],
            onTap: (i) => owedToUs ? openStudentFees(context, '${rows[i]['party']}') : openSupplierPage(context, '${rows[i]['party']}'),
          );
        },
      ),
    ]);
  }
}

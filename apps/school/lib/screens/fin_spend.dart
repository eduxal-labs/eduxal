// Finance > Expenditure and Budgets.
//
// Expenditure: record an expense (category, payee, the account it was paid from, department, a photo of the receipt), approvals for what is over a
// person's limit, a numbered payment voucher as a PDF with signature lines, history with search and filter, and expenses that repeat (rent, internet):
// suggested each month, never posted by themselves.
//
// Budgets: for a year or a term, for the school or a department, by account (income and spending); copy last year's with a percentage up or down;
// draft, sent, approved, then changed only by a recorded amendment; monitoring shows planned, ordered (promised), spent and left, with a warning (or a stop)
// when a request, order or expense goes over.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show ExpensesTab, monthName;
import 'finance_data.dart';
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';
import 'records_words.dart' show used;
import '../ui/select_field.dart' show wordField;

const _day = 86400000;
int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ _day) * _day;

/// The most this person may post alone for a kind of thing (fin_limits: 0 expense · 1 purchase · 2 refund · 3 journal · 4 supplier · 5 award). Null = no limit.
int? myLimit(SchoolCtx s, int kind) {
  if (s.access.owner) return null;
  final mine = s.access.held.map((h) => h.role).toSet();
  final amounts = [for (final r in s.db.select('SELECT role, amount FROM fin_limits WHERE kind = ?', [kind])) if (mine.contains(hexOf(r['role']))) r['amount'] as int];
  return amounts.isEmpty ? null : amounts.reduce((a, b) => a > b ? a : b);
}

/// Warns when an amount takes a budget over (the school's choice: off, warn or stop; stop is the server's refusal). True to go on.
Future<bool> budgetOk(BuildContext context, {required List<int> category, List<int>? department, required int amount, required int day}) async {
  final s = School.of(context);
  final mode = (s.db.value('SELECT budget FROM finrules LIMIT 1') as int?) ?? 0;
  if (mode == 0 || !s.access.anywhere('ledger', 'view') && !s.access.anywhere('ledger', 'dashboard')) return true;
  try {
    final d = await Books.get(s.id, 'check', {'category': hexOf(category), 'amount': amount, 'day': day, if (department != null) 'department': hexOf(department)});
    if (d['over'] != true) return true;
    final line = asRows(d['lines']).firstWhere((l) => l['over'] == true);
    final left = asInt(line['left']);
    if (!context.mounted) return false;
    if (mode == 2) {
      await sure(context, title: 'Over the budget', body: 'This takes "${line['name']}" over its budget: ${s.cash(left < 0 ? 0 : left)} is left and this is ${s.cash(amount)}. The school does not allow it.', yes: 'Understood');
      return false;
    }
    return await sure(context, title: 'Over the budget', body: 'This takes "${line['name']}" over its budget: ${s.cash(left < 0 ? 0 : left)} is left and this is ${s.cash(amount)}. Go on anyway?', yes: 'Go on');
  } catch (_) {
    return true;
  }
}

// ---- expenditure ----

class FinExpenditure extends StatelessWidget {
  const FinExpenditure({super.key, required this.n, this.start});
  final FinanceNumbers n;
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<(int, int)>(
      tables: const {'asks', 'repeats', 'expenses'},
      query: (db, s) => ((db.value('SELECT count(*) FROM asks WHERE status = 0') as int?) ?? 0, _dueCount(db)),
      builder: (context, c) {
        final (asks, due) = c;
        return Subs(
          start: start,
          items: [
            ('list', 'List'),
            if (a.anywhere('asks', 'list')) ('approvals', asks > 0 ? 'Approvals · $asks' : 'Approvals'),
            if (a.anywhere('repeats', 'list')) ('repeating', due > 0 ? 'Repeating · $due' : 'Repeating'),
          ],
          top: (context, key) => ActionBar(actions: [
            if (key == 'list') ('Add expense', Icons.add, a.anywhere('expenses', 'post') ? () => addExpense(context) : (a.anywhere('asks', 'ask') ? () => askExpense(context) : null), true),
            if (key == 'approvals') ('Ask to post an expense', Icons.add, a.anywhere('asks', 'ask') ? () => askExpense(context) : null, true),
            if (key == 'repeating') ('Add a repeating expense', Icons.add, a.anywhere('repeats', 'add') ? () => openRepeat(context) : null, true),
          ]),
          build: (context, key) => switch (key) {
            'approvals' => const AsksList(),
            'repeating' => const RepeatsList(),
            _ => ExpensesTab(n: n),
          },
        );
      },
    );
  }
}

int _dueCount(Db db) {
  final now = DateTime.now();
  var n = 0;
  for (final r in db.select('SELECT * FROM repeats WHERE active = 1')) {
    n += dueMonthsOf(r, now.year * 100 + now.month).isEmpty ? 0 : 1;
  }
  return n;
}

/// The months (yyyymm) a repeating expense is due and not yet posted, from the month after the last one up to this month.
List<int> dueMonthsOf(Map<String, Object?> r, int thisMonth) {
  int idx(int m) => (m ~/ 100) * 12 + (m % 100) - 1;
  int back(int i) => (i ~/ 12) * 100 + (i % 12) + 1;
  final every = (r['every'] as int?) ?? 1;
  final created = DateTime.fromMillisecondsSinceEpoch((r['created'] as int?) ?? 0, isUtc: true);
  var i = r['last'] != null ? idx(r['last'] as int) + every : idx(created.year * 100 + created.month);
  final out = <int>[];
  for (; i <= idx(thisMonth) && out.length < 24; i += every) {
    out.add(back(i));
  }
  return out;
}

/// Record an expense: category, payee, the account it is paid from, department, note. Above the person's limit it is asked for instead.
Future<void> addExpense(BuildContext context) async {
  final s = School.of(context);
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  if (cats.isEmpty) return;
  final limit = myLimit(s, 0), id = newId();
  final ok = await openForm(
    context,
    title: 'Add expense',
    intro: limit == null ? 'An expense stays in the books. A mistake is reversed, never changed.' : 'You may post up to ${s.cash(limit)} yourself; more than that is asked for and someone else approves it.',
    submit: 'Add',
    fields: [
      FieldSpec('category', 'Category', type: FieldType.select, required: true, value: hexOf(cats.first['id']), options: [for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      wordField('payee', 'Paid to', required: true, allowOther: true, used: used(s.db, 'expenses', 'payee')),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '0', options: methodOptions()),
      FieldSpec('account', 'Paid from', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', max: 80),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      const FieldSpec('note', 'Note', max: 500),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount'));
      final day = _midnight(v.ms('day')!), dep = v.text('department'), acc = v.text('account'), cat = bytesOf(v.text('category')!);
      if (limit != null && amount > limit) throw ApiError(0, 'over_limit', 'That is more than you may post alone (${s.cash(limit)}). Use "Ask to post an expense" so that someone else approves it.');
      if (!await budgetOk(context, category: cat, department: dep == null ? null : bytesOf(dep), amount: amount, day: day)) throw ApiError(0, 'cancelled', 'Not added.');
      if (!context.mounted || !await sure(context, title: 'Add ${s.cash(amount)}?', body: 'Post ${s.cash(amount)} paid to ${v.text('payee')} for ${s.db.first('SELECT name FROM categories WHERE id = ?', [cat])?['name']}, ${methodNames[int.parse(v.text('method') ?? '0')].toLowerCase()}.', yes: 'Add')) throw ApiError(0, 'cancelled', 'Not added.');
      final accB = acc == null ? null : bytesOf(acc);
      s.sync.act(
        'expenses',
        'post',
        ExpensesPost(id: id, category: cat, day: Int64(day), amount: Int64(amount), payee: v.text('payee')!, method: Int64(int.parse(v.text('method') ?? '0')), reference: v.text('reference'), department: dep == null ? null : bytesOf(dep), note: v.text('note'), account: accB),
        what: 'Added the expense for ${v.text('payee')}',
        local: (l) => l.put('expenses', {'id': id, 'category': cat, 'day': day, 'amount': amount, 'payee': v.text('payee'), 'method': int.parse(v.text('method') ?? '0'), 'reference': v.text('reference'), 'department': dep == null ? null : bytesOf(dep), 'note': v.text('note'), 'staff': s.meBytes, 'created': _now(), 'account': accB}),
      );
    },
  );
  if (ok) {
    done('Expense added. Add the photo of the receipt on its page.', offline: !s.sync.online);
  }
}

/// Ask for an expense above one's limit: someone with a higher limit approves it, and it is posted then.
Future<void> askExpense(BuildContext context) async {
  final s = School.of(context);
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  if (cats.isEmpty) return;
  final id = newId();
  final ok = await openForm(
    context,
    title: 'Ask to post an expense',
    intro: 'It waits for someone with a higher limit than yours. They approve it and it is posted then, with the date you give.',
    submit: 'Ask',
    fields: [
      FieldSpec('category', 'Category', type: FieldType.select, required: true, value: hexOf(cats.first['id']), options: [for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      wordField('payee', 'Paid to', required: true, allowOther: true, used: used(s.db, 'expenses', 'payee')),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '0', options: methodOptions()),
      FieldSpec('account', 'Paid from', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', max: 80),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      const FieldSpec('note', 'Note', max: 500),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), day = _midnight(v.ms('day')!), dep = v.text('department'), acc = v.text('account');
      s.sync.act(
        'asks',
        'ask',
        AsksAsk(id: id, category: bytesOf(v.text('category')!), day: Int64(day), amount: Int64(amount), payee: v.text('payee')!, method: Int64(int.parse(v.text('method') ?? '0')), reference: v.text('reference'), department: dep == null ? null : bytesOf(dep), note: v.text('note'), account: acc == null ? null : bytesOf(acc)),
        what: 'Asked to post ${s.cash(amount)} to ${v.text('payee')}',
        local: (l) => l.put('asks', {'id': id, 'kind': 0, 'category': bytesOf(v.text('category')!), 'day': day, 'amount': amount, 'payee': v.text('payee'), 'method': int.parse(v.text('method') ?? '0'), 'reference': v.text('reference'), 'department': dep == null ? null : bytesOf(dep), 'note': v.text('note'), 'status': 0, 'asker': s.meBytes, 'created': _now()}),
      );
    },
  );
  if (ok) done('Asked. Someone with a higher limit approves it.', offline: !s.sync.online);
}

const askSteps = ['Waiting', 'Approved and posted', 'Refused', 'Withdrawn'];

class AsksList extends StatelessWidget {
  const AsksList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'asks', 'categories'},
      query: (db, s) => db.select('SELECT k.*, c.name AS cname FROM asks k LEFT JOIN categories c ON c.id = k.category ORDER BY k.status, k.created DESC LIMIT 500'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('An expense above what a person may post alone is asked for here. Someone else, with a higher limit, approves it, and only then is it posted.'),
        FinList(
          id: 'fin-asks',
          what: 'requests',
          rows: rows,
          text: (k) => '${k['payee']} ${k['cname']}',
          specs: [FilterSpec('state', 'State', [for (var i = 0; i < askSteps.length; i++) ('$i', askSteps[i])])],
          match: (k, f) => f['state'] == null || '${k['status']}' == f['state'],
          empty: const EmptyPage(icon: Icons.request_quote_outlined, title: 'Nothing waits for approval', body: 'Expenses above a person\'s limit are asked for here.'),
          item: (context, k) => Item(
            icon: Icons.request_quote_outlined,
            tint: k['status'] == 0 ? Tint.amber : k['status'] == 1 ? Tint.teal : Tint.muted,
            title: '${k['payee']} · ${s.cash(k['amount'] as int?)}',
            meta: '${k['cname'] ?? ''} · ${dayText(k['day'] as int?)} · ${askSteps[((k['status'] as int?) ?? 0).clamp(0, 3)]}${k['reason'] != null ? ' · ${k['reason']}' : ''}',
            tag: k['asker'] == null ? null : 'asked by ${userName(s.db, k['asker'])}',
            chevron: k['status'] == 0,
            onTap: k['status'] == 0 ? () => openAsk(context, k) : null,
          ),
        ),
      ]),
    );
  }
}

Future<void> openAsk(BuildContext context, Map<String, Object?> k) async {
  final s = School.of(context), a = s.access;
  final mine = k['asker'] != null && hexOf(k['asker']) == a.me, limit = myLimit(s, 0), relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) == 1;
  final canApprove = a.anywhere('asks', 'approve') && (!mine || relaxed) && (limit == null || limit >= (k['amount'] as int));
  await sheet<void>(
    context,
    title: '${k['payee']} · ${s.cash(k['amount'] as int?)}',
    builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Line('For', '${s.db.first('SELECT name FROM categories WHERE id = ?', [k['category']])?['name'] ?? ''}'),
      Line('How', methodNames[((k['method'] as int?) ?? 0).clamp(0, 5)]),
      Line('Date', dayText(k['day'] as int?)),
      if (k['note'] != null) Line('Note', '${k['note']}'),
      if (k['asker'] != null) Line('Asked by', userName(s.db, k['asker'])),
      if (canApprove) SheetButtons(primary: 'Approve and post', onPrimary: () { Navigator.of(c).pop(); decideAsk(context, k, true); }, secondary: a.anywhere('asks', 'refuse') ? 'Refuse' : null, onSecondary: () { Navigator.of(c).pop(); decideAsk(context, k, false); }),
      if (!canApprove && mine && a.anywhere('asks', 'withdraw')) SheetButtons(primary: 'Withdraw', danger: true, onPrimary: () { Navigator.of(c).pop(); s.sync.act('asks', 'withdraw', AsksWithdraw(id: k['id'] as List<int>), what: 'Withdrew the request', local: (l) => l.put('asks', {...k, 'status': 3})); }),
      if (!canApprove && a.anywhere('asks', 'approve') && limit != null && limit < (k['amount'] as int)) const Padding(padding: EdgeInsets.only(top: 12), child: Note('This is more than you may approve. Someone with a higher limit does.')),
      if (!canApprove && mine && !relaxed) const Padding(padding: EdgeInsets.only(top: 12), child: Note('Someone else approves an expense you asked for.')),
    ]),
  );
}

Future<void> decideAsk(BuildContext context, Map<String, Object?> k, bool yes) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: yes ? 'Approve and post?' : 'Refuse',
    intro: yes ? 'Post ${s.cash(k['amount'] as int?)} paid to ${k['payee']}. It is added to the expenses with today\'s or the asked date.' : 'The expense of ${s.cash(k['amount'] as int?)} for ${k['payee']} is not posted. Say why.',
    submit: yes ? 'Approve and post' : 'Refuse',
    danger: !yes,
    fields: yes ? const [] : const [FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      if (yes) {
        s.sync.act('asks', 'approve', AsksApprove(id: k['id'] as List<int>, expense: newId()), what: 'Approved and posted ${s.cash(k['amount'] as int?)} to ${k['payee']}');
      } else {
        s.sync.act('asks', 'refuse', AsksRefuse(id: k['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the expense for ${k['payee']}', local: (l) => l.put('asks', {...k, 'status': 2, 'reason': v.text('reason')}));
      }
    },
  );
  if (ok) done(yes ? 'Approved. The expense is posted.' : 'Refused.', offline: !s.sync.online);
}

// ---- repeating expenses ----

Future<void> openRepeat(BuildContext context, {Map<String, Object?>? repeat}) async {
  final s = School.of(context);
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  final ok = await openForm(
    context,
    title: repeat == null ? 'A repeating expense' : 'Change it',
    intro: 'Rent, internet, a monthly fee. It is suggested when it is due; nothing is posted until someone says so.',
    submit: repeat == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('category', 'Category', type: FieldType.select, required: true, value: repeat == null ? hexOf(cats.first['id']) : hexOf(repeat['category']), options: [for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      FieldSpec('payee', 'Paid to', required: true, value: repeat?['payee'], max: 80),
      FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: repeat == null ? null : plainMoney(repeat['amount'] as int)),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '${repeat?['method'] ?? 0}', options: methodOptions()),
      FieldSpec('account', 'Paid from', type: FieldType.select, value: repeat?['account'] == null ? '' : hexOf(repeat!['account']), options: accountOptions(s.db)),
      FieldSpec('every', 'Comes every', type: FieldType.select, required: true, value: '${repeat?['every'] ?? 1}', options: const [('1', 'Month'), ('2', '2 months'), ('3', '3 months'), ('6', '6 months'), ('12', 'Year')]),
      FieldSpec('day', 'On the day of the month', type: FieldType.number, required: true, value: '${repeat?['day'] ?? 1}', hint: '1 to 28'),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, value: repeat?['department'] == null ? '' : hexOf(repeat!['department']), options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      FieldSpec('note', 'Note', value: repeat?['note'], max: 300),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), dep = v.text('department'), acc = v.text('account'), id = repeat == null ? newId() : repeat['id'] as List<int>;
      final day = int.tryParse(v.text('day') ?? '') ?? 0;
      if (day < 1 || day > 28) throw ApiError(0, 'bad_args', 'The day of the month is 1 to 28.');
      final m = {'id': id, 'category': bytesOf(v.text('category')!), 'payee': v.text('payee')!, 'amount': Int64(amount), 'method': Int64(int.parse(v.text('method') ?? '0')), 'account': acc == null ? null : bytesOf(acc), 'department': dep == null ? null : bytesOf(dep), 'note': v.text('note'), 'every': Int64(int.parse(v.text('every') ?? '1')), 'day': Int64(day)};
      if (repeat == null) {
        s.sync.act('repeats', 'add', RepeatsAdd(id: id, category: m['category'] as List<int>, payee: m['payee'] as String, amount: m['amount'] as Int64, method: m['method'] as Int64, account: m['account'] as List<int>?, department: m['department'] as List<int>?, note: m['note'] as String?, every: m['every'] as Int64, day: m['day'] as Int64), what: 'Added the repeating expense ${v.text('payee')}', local: (l) => l.put('repeats', {'id': id, 'category': m['category'], 'payee': m['payee'], 'amount': amount, 'method': int.parse(v.text('method') ?? '0'), 'account': m['account'], 'department': m['department'], 'note': m['note'], 'every': int.parse(v.text('every') ?? '1'), 'day': day, 'active': 1, 'staff': s.meBytes, 'created': _now()}));
      } else {
        s.sync.act('repeats', 'edit', RepeatsEdit(id: id, category: m['category'] as List<int>, payee: m['payee'] as String, amount: m['amount'] as Int64, method: m['method'] as Int64, account: m['account'] as List<int>?, department: m['department'] as List<int>?, note: m['note'] as String?, every: m['every'] as Int64, day: m['day'] as Int64), what: 'Changed the repeating expense ${v.text('payee')}');
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class RepeatsList extends StatelessWidget {
  const RepeatsList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final now = DateTime.now(), thisMonth = now.year * 100 + now.month;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'repeats', 'categories'},
      query: (db, s) => db.select('SELECT r.*, c.name AS cname FROM repeats r LEFT JOIN categories c ON c.id = r.category ORDER BY r.active DESC, r.payee'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Expenses that come again: rent, internet, a monthly fee. When one is due it shows here; press Post to add that month\'s expense. Nothing is posted by itself.'),
        if (rows.isEmpty)
          const EmptyPage(icon: Icons.event_repeat_outlined, title: 'No repeating expenses', body: 'Add rent, internet or anything else that comes every month.')
        else
          Group(title: 'Repeating expenses', top: 8, children: [
            for (final r in rows)
              Builder(builder: (c) {
                final due = r['active'] == 1 ? dueMonthsOf(r, thisMonth) : const <int>[];
                return Item(
                  icon: Icons.event_repeat_outlined,
                  tint: due.isNotEmpty ? Tint.amber : r['active'] == 1 ? Tint.ink : Tint.muted,
                  title: '${r['payee']} · ${s.cash(r['amount'] as int?)}',
                  meta: '${r['cname'] ?? ''} · every ${r['every'] == 1 ? 'month' : '${r['every']} months'}, day ${r['day']}${r['active'] == 1 ? '' : ' · stopped'}${due.isNotEmpty ? ' · due: ${monthName(due.first)}${due.length > 1 ? ' and ${due.length - 1} more' : ''}' : ''}',
                  action: due.isNotEmpty && s.access.anywhere('repeats', 'post') ? 'Post' : null,
                  onAction: due.isEmpty ? null : () => postRepeat(context, r, due.first),
                  trailing: s.access.anywhere('repeats', 'edit')
                      ? PopupMenuButton<String>(
                          tooltip: 'More',
                          icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                          onSelected: (v) {
                            if (v == 'edit') openRepeat(context, repeat: r);
                            if (v == 'stop') s.sync.act('repeats', r['active'] == 1 ? 'stop' : 'start', r['active'] == 1 ? RepeatsStop(id: r['id'] as List<int>) : RepeatsStart(id: r['id'] as List<int>), what: r['active'] == 1 ? 'Stopped ${r['payee']}' : 'Started ${r['payee']}', local: (l) => l.put('repeats', {...r, 'active': r['active'] == 1 ? 0 : 1}));
                          },
                          itemBuilder: (_) => [const PopupMenuItem(value: 'edit', child: Text('Change')), PopupMenuItem(value: 'stop', child: Text(r['active'] == 1 ? 'Stop' : 'Start again'))],
                        )
                      : null,
                );
              }),
          ]),
      ]),
    );
  }
}

Future<void> postRepeat(BuildContext context, Map<String, Object?> r, int month) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Post ${monthName(month)}',
    intro: '${r['payee']}: ${s.cash(r['amount'] as int?)} for ${monthName(month)}. Change the amount if this month is different.',
    submit: 'Post',
    fields: [FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: plainMoney(r['amount'] as int))],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount'));
      if (!await budgetOk(context, category: r['category'] as List<int>, department: r['department'] as List<int>?, amount: amount, day: _midnight(_now()))) throw ApiError(0, 'cancelled', 'Not posted.');
      if (!context.mounted || !await sure(context, title: 'Post ${s.cash(amount)}?', body: 'Post ${s.cash(amount)} paid to ${r['payee']} for ${monthName(month)}.', yes: 'Post')) throw ApiError(0, 'cancelled', 'Not posted.');
      s.sync.act('repeats', 'post', RepeatsPost(id: r['id'] as List<int>, month: Int64(month), expense: newId(), amount: Int64(amount)), what: 'Posted ${r['payee']} for ${monthName(month)}', local: (l) => l.put('repeats', {...r, 'last': month}));
    },
  );
  if (ok) done('Posted.', offline: !s.sync.online);
}

/// The payment voucher of an expense, as a PDF.
Future<void> saveVoucher(BuildContext context, Map<String, Object?> e) async {
  final s = School.of(context);
  final head = await letterhead(context);
  final cat = s.db.first('SELECT name FROM categories WHERE id = ?', [e['category']])?['name'] as String?;
  final dep = e['department'] == null ? null : s.db.first('SELECT name FROM departments WHERE id = ?', [e['department']])?['name'] as String?;
  final prefix = (s.db.value('SELECT prefix FROM counters WHERE kind = 1') as String?) ?? 'PV-';
  final original = e['reverses'] != null ? s.db.first('SELECT * FROM expenses WHERE id = ?', [e['reverses']]) : e;
  final reversal = e['reverses'] == null ? s.db.first('SELECT * FROM expenses WHERE reverses = ?', [e['id']]) : e;
  final number = original?['voucher'] == null ? 'waiting' : '$prefix${original!['voucher'].toString().padLeft(5, '0')}';
  final bytes = await voucherPdf(
    head: head,
    number: number,
    day: (original ?? e)['day'] as int,
    payee: '${(original ?? e)['payee']}',
    category: cat ?? '',
    department: dep,
    amount: (original ?? e)['amount'] as int,
    currency: s.currency,
    cash: s.cash,
    method: methodNames[(((original ?? e)['method'] as int?) ?? 0).clamp(0, 5)],
    reference: (original ?? e)['reference'] as String?,
    account: s.db.first('SELECT name FROM bankaccts WHERE id = ?', [(original ?? e)['account']])?['name'] as String?,
    note: (original ?? e)['note'] as String?,
    preparedBy: (original ?? e)['staff'] == null ? null : userName(s.db, (original ?? e)['staff']),
    reversed: reversal != null,
    reversedWhy: reversal?['reason'] as String?,
  );
  if (context.mounted) await saveFile(context, title: 'Save the voucher', name: 'voucher-$number.pdf', bytes: bytes, said: 'Voucher saved as a PDF.');
}

// ---- budgets ----

const budgetSteps = ['Draft', 'Sent for approval', 'Approved'];

class FinBudgets extends StatelessWidget {
  const FinBudgets({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ActionBar(actions: [('New budget', Icons.add, a.anywhere('budgets', 'create') ? () => openBudgetForm(context) : null, true)]),
      const Explain('A budget says what the school plans to take in and spend, by account, for a year or a term. Once it is approved it changes only by an amendment that says why.'),
      SchoolWatch<List<Map<String, Object?>>>(
        tables: const {'budgets', 'departments', 'terms'},
        query: (db, s) => db.select('SELECT b.*, d.name AS dname, t.name AS tname FROM budgets b LEFT JOIN departments d ON d.id = b.department LEFT JOIN terms t ON t.id = b.term ORDER BY b.year DESC, b.status DESC, b.name'),
        builder: (context, rows) => FinList(
          id: 'fin-budgets',
          what: 'budgets',
          rows: rows,
          text: (b) => '${b['name']} ${b['dname'] ?? ''} ${b['year']}',
          specs: [FilterSpec('state', 'State', [for (var i = 0; i < budgetSteps.length; i++) ('$i', budgetSteps[i])]), FilterSpec('year', 'Year', [for (final y in ({for (final b in rows) b['year']}.toList()..sort((x, y) => (y as int).compareTo(x as int)))) ('$y', '$y')])],
          match: (b, f) => (f['state'] == null || '${b['status']}' == f['state']) && (f['year'] == null || '${b['year']}' == f['year']),
          empty: EmptyPage(icon: Icons.savings_outlined, title: 'No budgets yet', body: 'Make a budget for a year or a term, for the whole school or a department.', addIcon: a.anywhere('budgets', 'create') ? Icons.add : null, addLabel: a.anywhere('budgets', 'create') ? 'New budget' : null, onAdd: a.anywhere('budgets', 'create') ? () => openBudgetForm(context) : null),
          item: (context, b) => Item(icon: Icons.savings_outlined, tint: b['status'] == 2 ? Tint.teal : Tint.amber, title: '${b['name']}', meta: '${b['kind'] == 1 ? '${b['tname'] ?? 'Term'}' : 'Year ${b['year']}'} · ${b['dname'] ?? 'Whole school'} · ${budgetSteps[((b['status'] as int?) ?? 0).clamp(0, 2)]}', chevron: true, onTap: () => go(context, BudgetPage(id: hexOf(b['id'])))),
        ),
      ),
    ]);
  }
}

Future<void> openBudgetForm(BuildContext context, {Map<String, Object?>? budget}) async {
  final s = School.of(context);
  final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC'), deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  final ok = await openForm(
    context,
    title: budget == null ? 'New budget' : 'Change the budget',
    submit: budget == null ? 'Make' : 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 80, value: budget?['name'] ?? 'Budget ${DateTime.now().year}'),
      FieldSpec('kind', 'For', type: FieldType.select, required: true, value: '${budget?['kind'] ?? 0}', options: const [('0', 'A year'), ('1', 'A term')]),
      FieldSpec('year', 'Year', type: FieldType.number, required: true, value: '${budget?['year'] ?? DateTime.now().year}'),
      if (terms.isNotEmpty) FieldSpec('term', 'Term (for a term budget)', type: FieldType.select, value: budget?['term'] == null ? hexOf(terms.first['id']) : hexOf(budget!['term']), options: [for (final t in terms) (hexOf(t['id']), t['name'] as String)]),
      if (deps.isNotEmpty) FieldSpec('department', 'For', type: FieldType.select, value: budget?['department'] == null ? '' : hexOf(budget!['department']), options: [('', 'The whole school'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      FieldSpec('note', 'Note', max: 500, value: budget?['note']),
    ],
    onSubmit: (v) async {
      final kind = int.parse(v.text('kind') ?? '0'), year = int.tryParse(v.text('year') ?? '') ?? 0, term = v.text('term'), dep = v.text('department');
      if (year < 2000 || year > 2100) throw ApiError(0, 'bad_args', 'Give a year such as ${DateTime.now().year}.');
      final id = budget == null ? newId() : budget['id'] as List<int>;
      if (budget == null) {
        s.sync.act('budgets', 'create', BudgetsCreate(id: id, name: v.text('name')!, kind: Int64(kind), year: Int64(year), term: kind == 1 && term != null ? bytesOf(term) : null, department: dep == null ? null : bytesOf(dep), note: v.text('note')), what: 'Made the budget ${v.text('name')}', local: (l) => l.put('budgets', {'id': id, 'name': v.text('name'), 'kind': kind, 'year': year, 'term': kind == 1 && term != null ? bytesOf(term) : null, 'department': dep == null ? null : bytesOf(dep), 'note': v.text('note'), 'status': 0, 'staff': s.meBytes, 'created': _now(), 'updated': _now()}));
      } else {
        s.sync.act('budgets', 'edit', BudgetsEdit(id: id, name: v.text('name')!, kind: Int64(kind), year: Int64(year), term: kind == 1 && term != null ? bytesOf(term) : null, department: dep == null ? null : bytesOf(dep), note: v.text('note')), what: 'Changed the budget ${v.text('name')}');
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'budgets', 'budget_lines', 'accounts', 'amendments', 'departments', 'terms'},
      query: (db, s) {
        final b = db.first('SELECT b.*, d.name AS dname, t.name AS tname FROM budgets b LEFT JOIN departments d ON d.id = b.department LEFT JOIN terms t ON t.id = b.term WHERE b.id = ?', [bytesOf(id)]);
        if (b == null) return null;
        return {...b, 'lines': db.select('SELECT l.*, a.name AS aname, a.code AS code, a.type AS atype FROM budget_lines l JOIN accounts a ON a.id = l.account WHERE l.budget = ? ORDER BY a.code', [bytesOf(id)]), 'amendments': db.select('SELECT m.*, a.name AS aname FROM amendments m JOIN budget_lines l ON l.id = m.line LEFT JOIN accounts a ON a.id = l.account WHERE l.budget = ? ORDER BY m.created DESC', [bytesOf(id)])};
      },
      builder: (context, b) {
        if (b == null) return const DrillPage(title: 'Budget', children: [Note('This budget is not here any more.')]);
        final status = b['status'] as int, lines = b['lines'] as List<Map<String, Object?>>, mineMade = b['staff'] != null && hexOf(b['staff']) == a.me;
        final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) == 1;
        final tools = <Widget>[
          if (status == 0 && a.anywhere('budgets', 'edit')) tipButton('Change', Icons.edit_outlined, () => openBudgetForm(context, budget: b)),
          if (a.anywhere('budgets', 'copy')) tipButton('Copy', Icons.copy_outlined, () => copyBudget(context, b)),
          if (status == 0 && a.anywhere('budgets', 'discard')) tipButton('Discard', Icons.delete_outline, () async {
            if (!await sure(context, title: 'Discard this budget?', body: 'The draft "${b['name']}" and its lines are removed.', yes: 'Discard', danger: true)) return;
            s.sync.act('budgets', 'discard', BudgetsDiscard(id: b['id'] as List<int>), what: 'Discarded the budget ${b['name']}', local: (l) => l.remove('budgets', {'id': b['id']}));
            if (context.mounted) Navigator.of(context).pop();
          }, danger: true),
        ];
        return DrillPage(
          title: '${b['name']}',
          subtitle: '${b['kind'] == 1 ? b['tname'] ?? 'Term' : 'Year ${b['year']}'} · ${b['dname'] ?? 'Whole school'} · ${budgetSteps[status.clamp(0, 2)]}',
          actions: tools,
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (status == 0 && a.anywhere('budget_lines', 'set')) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () => openBudgetLine(context, b), icon: const Icon(Icons.add, size: 18), label: const Text('Add a line')),
              if (status == 0 && lines.isNotEmpty && a.anywhere('budgets', 'submit')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () { s.sync.act('budgets', 'submit', BudgetsSubmit(id: b['id'] as List<int>), what: 'Sent the budget for approval', local: (l) => l.put('budgets', {...b, 'status': 1})); }, icon: const Icon(Icons.send_outlined, size: 18), label: const Text('Send for approval')),
              if (status == 1 && a.anywhere('budgets', 'approve') && (!mineMade || relaxed)) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () async {
                if (!await sure(context, title: 'Approve "${b['name']}"?', body: 'Approve a budget of ${s.cash(lines.where((l) => l['atype'] == 4).fold<int>(0, (t, l) => t + (l['amount'] as int)))} to spend. After this it changes only by an amendment.', yes: 'Approve')) return;
                s.sync.act('budgets', 'approve', BudgetsApprove(id: b['id'] as List<int>), what: 'Approved the budget ${b['name']}', local: (l) => l.put('budgets', {...b, 'status': 2, 'approver': s.meBytes}));
              }, icon: const Icon(Icons.check, size: 18), label: const Text('Approve')),
              if (status == 1 && a.anywhere('budgets', 'withdraw')) OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () { s.sync.act('budgets', 'withdraw', BudgetsWithdraw(id: b['id'] as List<int>), what: 'Took the budget back', local: (l) => l.put('budgets', {...b, 'status': 0})); }, child: const Text('Take back')),
              if (status == 1 && a.anywhere('budgets', 'approve') && mineMade && !relaxed) const Note('Someone else approves a budget you made.', tint: Tint.muted),
            ]),
            const SizedBox(height: 14),
            // The head of a department has no chart of accounts on the device: the school gives the budget with the names of its accounts.
            if (!a.anywhere('accounts', 'list'))
              BooksView(what: 'budget', query: {'id': id}, builder: (context, d) => asRows(d['lines']).isEmpty ? const Note('No lines yet.') : BudgetMonitor(d: d, b: b))
            else if (lines.isEmpty)
              const Note('No lines yet. Add what is planned for each income and spending account.')
            else if (status == 2)
              BooksView(what: 'budget', query: {'id': id}, refresh: lines.length, builder: (context, d) => BudgetMonitor(d: d, b: b))
            else
              BudgetDraftLines(b: b, lines: lines),
            if ((b['amendments'] as List).isNotEmpty)
              Group(title: 'Amendments', top: 22, children: [for (final m in b['amendments'] as List<Map<String, Object?>>) Item(icon: Icons.edit_note, title: '${m['aname'] == null ? '' : '${m['aname']}: '}${s.cash(m['before'] as int?)} to ${s.cash(m['after'] as int?)}', meta: '${m['reason']} · ${userName(s.db, m['staff'])}, ${when(m['created'] as int?)}')]),
          ],
        );
      },
    );
  }
}

class BudgetDraftLines extends StatelessWidget {
  const BudgetDraftLines({super.key, required this.b, required this.lines});
  final Map<String, Object?> b;
  final List<Map<String, Object?>> lines;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final income = lines.where((l) => l['atype'] == 3).toList(), spend = lines.where((l) => l['atype'] == 4).toList();
    Widget group(String title, List<Map<String, Object?>> list) => list.isEmpty ? const SizedBox.shrink() : Group(title: title, top: 14, children: [
      for (final l in list)
        Item(icon: Icons.tag, title: '${l['code']} ${l['aname']}', meta: l['note'] as String?, right: s.cash(l['amount'] as int?), chevron: true, onTap: () => openBudgetLine(context, b, line: l), trailing: s.access.anywhere('budget_lines', 'remove') ? tipButton('Remove', Icons.close, () { s.sync.act('budget_lines', 'remove', BudgetLinesRemove(id: l['id'] as List<int>), what: 'Removed a budget line', local: (x) => x.remove('budget_lines', {'id': l['id']})); }) : null),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      group('Income planned', income),
      group('Spending planned', spend),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text('Income ${s.cash(income.fold<int>(0, (t, l) => t + (l['amount'] as int)))} · Spending ${s.cash(spend.fold<int>(0, (t, l) => t + (l['amount'] as int)))}', style: Ex.text(size: 13, color: kMuted))),
    ]);
  }
}

class BudgetMonitor extends StatelessWidget {
  const BudgetMonitor({super.key, required this.d, required this.b});
  final Map<String, Object?> d;
  final Map<String, Object?> b;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash, may = b['status'] == 2 && s.access.anywhere('budget_lines', 'amend');
    final lines = asRows(d['lines']);
    List<List<String>> rows(int type) => [for (final l in lines.where((l) => asInt(l['type']) == type)) ['${l['code']} ${l['name']}', c(asInt(l['planned'])), type == 4 ? c(asInt(l['promised'])) : '', c(asInt(l['spent'])), c(asInt(l['left']))]];
    final spend = lines.where((l) => asInt(l['type']) == 4).toList(), income = lines.where((l) => asInt(l['type']) == 3).toList();
    int sum(List<Map<String, Object?>> list, String k) => list.fold<int>(0, (t, l) => t + asInt(l[k]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('Planned is what the budget allows. Ordered is promised but not yet spent (approved requests and orders). Spent is in the books. Left is what remains.'),
      if (spend.isNotEmpty) ...[
        const GroupTitle('Spending'),
        FinTable(heads: const ['Account', 'Planned', 'Ordered', 'Spent', 'Left'], wide: const [1, 2, 3, 4], rows: rows(4), sums: ['Total', c(sum(spend, 'planned')), c(sum(spend, 'promised')), c(sum(spend, 'spent')), c(sum(spend, 'left'))], onTap: may ? (i) => _line(context, spend[i]) : null),
      ],
      if (income.isNotEmpty) ...[
        const SizedBox(height: 14),
        const GroupTitle('Income'),
        FinTable(heads: const ['Account', 'Planned', '', 'Received', 'To come'], wide: const [1, 3, 4], rows: rows(3), sums: ['Total', c(sum(income, 'planned')), '', c(sum(income, 'spent')), c(sum(income, 'planned') - sum(income, 'spent'))], onTap: may ? (i) => _line(context, income[i]) : null),
      ],
      if (may) Padding(padding: const EdgeInsets.only(top: 14), child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () => amendBudget(context, b), icon: const Icon(Icons.edit_note, size: 18), label: const Text('Amend a figure'))),
    ]);
  }

  void _line(BuildContext context, Map<String, Object?> l) => amendBudget(context, b, account: '${l['account']}');
}

Future<void> openBudgetLine(BuildContext context, Map<String, Object?> b, {Map<String, Object?>? line}) async {
  final s = School.of(context);
  final accounts = s.db.select('SELECT id, code, name, type FROM accounts WHERE closed = 0 AND type IN (3, 4) ORDER BY type DESC, code');
  final ok = await openForm(
    context,
    title: line == null ? 'Add a line' : 'Change the line',
    intro: 'What is planned for one account: income to take in, or spending to keep within.',
    submit: line == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('account', 'Account', type: FieldType.select, required: true, value: line == null ? hexOf(accounts.first['id']) : hexOf(line['account']), options: [for (final a in accounts) (hexOf(a['id']), '${a['code']} ${a['name']} (${a['type'] == 3 ? 'income' : 'spending'})')]),
      FieldSpec('amount', 'Amount planned', type: FieldType.money, required: true, value: line == null ? null : plainMoney(line['amount'] as int)),
      FieldSpec('note', 'Note', max: 200, value: line?['note']),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), id = line == null ? newId() : line['id'] as List<int>, acc = bytesOf(v.text('account')!);
      s.sync.act('budget_lines', 'set', BudgetLinesSet(id: id, budget: b['id'] as List<int>, account: acc, amount: Int64(amount), note: v.text('note')), what: 'Set a budget line to ${s.cash(amount)}', local: (l) => l.put('budget_lines', {'id': id, 'budget': b['id'], 'account': acc, 'amount': amount, 'note': v.text('note'), 'position': 99}));
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

/// After approval a figure changes only by an amendment that says why.
Future<void> amendBudget(BuildContext context, Map<String, Object?> b, {String? account}) async {
  final s = School.of(context);
  final accounts = s.db.select('SELECT id, code, name FROM accounts WHERE closed = 0 AND type IN (3, 4) ORDER BY type DESC, code');
  final ok = await openForm(
    context,
    title: 'Amend the budget',
    intro: 'The budget is approved, so a figure changes only by an amendment. It is recorded with your name, the time and the reason, and the old figure stays in the list below.',
    submit: 'Amend',
    fields: [
      FieldSpec('account', 'Account', type: FieldType.select, required: true, value: account ?? hexOf(accounts.first['id']), options: [for (final a in accounts) (hexOf(a['id']), '${a['code']} ${a['name']}')]),
      const FieldSpec('amount', 'New amount', type: FieldType.money, required: true),
      const FieldSpec('reason', 'Why', required: true, max: 300),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount'));
      if (!await sure(context, title: 'Amend to ${s.cash(amount)}?', body: 'Change this figure of "${b['name']}" to ${s.cash(amount)}: ${v.text('reason')}', yes: 'Amend')) throw ApiError(0, 'cancelled', 'Not amended.');
      s.sync.act('budget_lines', 'amend', BudgetLinesAmend(id: newId(), budget: b['id'] as List<int>, account: bytesOf(v.text('account')!), amount: Int64(amount), reason: v.text('reason')!), what: 'Amended the budget to ${s.cash(amount)}');
    },
  );
  if (ok) done('Amended.', offline: !s.sync.online);
}

Future<void> copyBudget(BuildContext context, Map<String, Object?> b) async {
  final s = School.of(context);
  final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC');
  final ok = await openForm(
    context,
    title: 'Copy this budget',
    intro: 'A new draft with the same lines, each a percentage more or less. Use a minus for less (-5 takes 5 percent off).',
    submit: 'Copy',
    fields: [
      FieldSpec('name', 'Name', required: true, value: '${b['name']} (copy)', max: 80),
      FieldSpec('year', 'Year', type: FieldType.number, required: true, value: '${(b['year'] as int) + 1}'),
      if (b['kind'] == 1 && terms.isNotEmpty) FieldSpec('term', 'Term', type: FieldType.select, value: hexOf(terms.first['id']), options: [for (final t in terms) (hexOf(t['id']), t['name'] as String)]),
      const FieldSpec('percent', 'Up or down by (percent)', type: FieldType.number, required: true, value: '0'),
    ],
    onSubmit: (v) async {
      final pct = int.tryParse((v.text('percent') ?? '').replaceAll('+', '')), year = int.tryParse(v.text('year') ?? '');
      if (pct == null || pct < -90 || pct > 500) throw ApiError(0, 'bad_args', 'Percent is a whole number from -90 to 500.');
      if (year == null || year < 2000 || year > 2100) throw ApiError(0, 'bad_args', 'Give a year such as ${DateTime.now().year}.');
      final term = v.text('term');
      s.sync.act('budgets', 'copy', BudgetsCopy(id: newId(), source: b['id'] as List<int>, name: v.text('name')!, year: Int64(year), term: term == null ? null : bytesOf(term), percent: Int64(pct)), what: 'Copied the budget ${b['name']}');
    },
  );
  if (ok) done('Copied as a draft.', offline: !s.sync.online);
}

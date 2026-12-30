// Finance > Settings: the rules of the school's money. Fee categories and which account each uses, expense categories and theirs, which account each way
// of paying goes into, what each role may approve or post alone, numbering (a prefix and the next number, never backwards), when a payment waits for a second
// person, what a budget does when it is overrun, when quotations are needed, and the permissions (the roles page at Finance). Switches, never checkboxes.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'finance_settings.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

class FinSettings extends StatelessWidget {
  const FinSettings({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return Subs(
      start: start,
      items: [
        ('rules', 'Rules'),
        if (a.anywhere('mapping', 'list')) ('accounts', 'Accounts'),
        if (a.anywhere('fin_limits', 'list')) ('limits', 'Limits'),
        if (a.anywhere('counters', 'list')) ('numbers', 'Numbers'),
        if (canSetFinanceSettings(a)) ('school', 'School'),
      ],
      build: (context, key) => switch (key) {
        'accounts' => const MappingTab(),
        'limits' => const LimitsTab(),
        'numbers' => const NumbersTab(),
        'school' => const FinanceSettingsTab(),
        _ => const RulesTab(),
      },
    );
  }
}

// ---- rules ----

const _budgetModes = [('0', 'Off'), ('1', 'Warn'), ('2', 'Stop')];

class RulesTab extends StatelessWidget {
  const RulesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    final canSet = a.anywhere('finrules', 'set');
    return SchoolWatch<(Map<String, Object?>?, Map<String, Object?>?, List<Map<String, Object?>>)>(
      tables: const {'finrules', 'settings', 'categories'},
      query: (db, s) => (db.first('SELECT * FROM finrules LIMIT 1'), db.first('SELECT * FROM settings LIMIT 1'), db.select('SELECT * FROM categories ORDER BY builtin DESC, name')),
      builder: (context, d) {
        final (r, st, cats) = d;
        void set(FinrulesSet m, String what, Map<String, Object?> patch) => s.sync.act('finrules', 'set', m, what: what, local: (l) => l.put('finrules', {...?r, ...patch}));
        final mode = (r?['budget'] as int?) ?? 0, small = (r?['small'] as int?) ?? 0, quotes = (r?['quotes'] as int?) ?? 0, startMonth = (r?['yearstart'] as int?) ?? 1;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Group(title: 'Who does what', top: 8, children: [
            if (a.owner) switchRow(icon: Icons.person_outline, title: 'One person may do every step', meta: 'For a small school. Normally the person who asks, the person who approves and the person who pays must be different.', value: (st?['relaxed'] as int?) == 1, tint: (st?['relaxed'] as int?) == 1 ? Tint.amber : Tint.muted, onChanged: (v) => switchRelax(context, v)),
            switchRow(icon: Icons.hourglass_empty, title: 'A second person confirms bank deposits and cheques', meta: 'Until then the money does not count and has no receipt.', value: (r?['verify'] as int?) == 1, onChanged: canSet ? (v) => set(FinrulesSet(verify: v), 'Confirmation of deposits turned ${v ? 'on' : 'off'}', {'verify': v ? 1 : 0}) : null),
          ]),
          Group(title: 'Budgets', top: 18, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('When a request, order or expense goes over its budget', style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(const ['Nothing is checked.', 'It is allowed, but the person is warned first.', 'It is not allowed.'][mode.clamp(0, 2)], style: Ex.text(size: 13, color: kMuted)),
                const SizedBox(height: 10),
                Segments<String>(items: _budgetModes, value: '$mode', onChanged: (v) {
                  if (canSet) set(FinrulesSet(budget: Int64(int.parse(v))), 'Budget rule changed', {'budget': int.parse(v)});
                }),
              ]),
            ),
          ]),
          Group(title: 'Buying', top: 18, children: [
            Item(icon: Icons.request_quote_outlined, title: 'Small purchases', meta: small == 0 ? 'No limit set: every purchase follows the same steps.' : 'Purchases up to ${s.cash(small)} may skip quotations.', chevron: canSet, onTap: canSet ? () => _small(context, small, quotes) : null),
            Item(icon: Icons.fact_check_outlined, title: 'Quotations needed above that', meta: quotes == 0 ? 'None asked for.' : '$quotes quotations, and one chosen with a reason.', chevron: canSet, onTap: canSet ? () => _small(context, small, quotes) : null),
          ]),
          Group(title: 'The financial year', top: 18, children: [
            Item(icon: Icons.event_outlined, title: 'Starts in', meta: const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][startMonth.clamp(1, 12)], chevron: canSet, onTap: canSet ? () => _startMonth(context, startMonth) : null),
          ]),
          Group(title: 'Expense categories', top: 18, trailing: a.anywhere('categories', 'add') ? tipButton('Add a category', Icons.add, () => _addCategory(context)) : null, children: [
            for (final c in cats)
              Item(
                icon: Icons.tag,
                title: '${c['name']}',
                meta: c['builtin'] == 1 ? 'Built in' : null,
                trailing: c['builtin'] == 1 || !(a.anywhere('categories', 'rename') || a.anywhere('categories', 'remove'))
                    ? null
                    : PopupMenuButton<String>(tooltip: 'More', icon: const Icon(LucideIcons.ellipsisVertical, size: 20), onSelected: (v) => v == 'rename' ? _rename(context, c) : _remove(context, c), itemBuilder: (_) => [if (a.anywhere('categories', 'rename')) const PopupMenuItem(value: 'rename', child: Text('Rename')), if (a.anywhere('categories', 'remove')) const PopupMenuItem(value: 'remove', child: Text('Remove'))]),
              ),
          ]),
          if (a.anywhere('permissions', 'view') || a.owner)
            Group(title: 'Permissions', top: 18, children: [Item(icon: Icons.key_outlined, title: 'Who may do what in Finance', meta: 'Open the roles page: each role\'s lines for the books, money in, spending and pay.', chevron: true, onTap: () => s.openSection('people.roles.permissions'))]),
        ]);
      },
    );
  }

  Future<void> _small(BuildContext context, int small, int quotes) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Buying rules', intro: 'Purchases up to the small amount follow fewer steps. Above it, the school asks for quotations and one is chosen. Leave them at zero to ask for nothing.', submit: 'Save', fields: [
      FieldSpec('small', 'Small purchases up to', type: FieldType.money, value: small == 0 ? null : plainMoney(small)),
      FieldSpec('quotes', 'Quotations needed above that', type: FieldType.select, value: '$quotes', options: [for (var i = 0; i <= 5; i++) ('$i', i == 0 ? 'None' : '$i')]),
    ], onSubmit: (v) async {
      s.sync.act('finrules', 'set', FinrulesSet(small: Int64(centsFrom(v.text('small')) ?? 0), quotes: Int64(int.parse(v.text('quotes') ?? '0'))), what: 'Buying rules changed');
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _startMonth(BuildContext context, int now) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'The financial year starts in', submit: 'Save', fields: [FieldSpec('m', 'Month', type: FieldType.select, required: true, value: '$now', options: [for (var i = 1; i <= 12; i++) ('$i', const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][i])])], onSubmit: (v) async {
      s.sync.act('finrules', 'set', FinrulesSet(yearstart: Int64(int.parse(v.text('m') ?? '1'))), what: 'Financial year start changed');
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _addCategory(BuildContext context) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Add an expense category', submit: 'Add', fields: const [FieldSpec('name', 'Name', required: true, max: 40)], onSubmit: (v) async {
      final id = newId();
      s.sync.act('categories', 'add', CategoriesAdd(id: id, name: v.text('name')!), what: 'Added the category ${v.text('name')}', local: (l) => l.put('categories', {'id': id, 'name': v.text('name'), 'builtin': 0, 'created': _now()}));
    });
    if (ok) done('Added. It uses "Other expenses" until you choose its account (Accounts).', offline: !s.sync.online);
  }

  Future<void> _rename(BuildContext context, Map<String, Object?> c) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Rename', submit: 'Save', fields: [FieldSpec('name', 'Name', required: true, max: 40, value: c['name'])], onSubmit: (v) async => s.sync.act('categories', 'rename', CategoriesRename(id: c['id'] as List<int>, name: v.text('name')!), what: 'Renamed the category', local: (l) => l.put('categories', {...c, 'name': v.text('name')})));
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _remove(BuildContext context, Map<String, Object?> c) async {
    final s = School.of(context);
    if (!await sure(context, title: 'Remove ${c['name']}?', body: 'A category that has been used cannot be removed.', yes: 'Remove', danger: true)) return;
    s.sync.act('categories', 'remove', CategoriesRemove(id: c['id'] as List<int>), what: 'Removed the category ${c['name']}', local: (l) => l.remove('categories', {'id': c['id']}));
  }
}

// ---- which account each thing uses ----

class MappingTab extends StatelessWidget {
  const MappingTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), can = s.access.anywhere('mapping', 'set');
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<String>)>(
      tables: const {'mapping', 'accounts', 'bankaccts', 'categories', 'fees', 'stat_rates'},
      query: (db, s) => (db.select('SELECT * FROM mapping'), db.select('SELECT id, code, name, type FROM accounts WHERE closed = 0 ORDER BY code'), db.select('SELECT id, name FROM bankaccts WHERE closed = 0 ORDER BY kind, name'), [for (final r in db.select('SELECT DISTINCT lower(trim(name)) AS n FROM fees ORDER BY n')) '${r['n']}']),
      builder: (context, d) {
        final (map, accounts, banks, feeNames) = d;
        String? target(int kind, String key) => map.where((m) => m['kind'] == kind && m['key'] == key).map((m) => hexOf(m['target'])).firstOrNull;
        String account(String? id) => accounts.where((a) => hexOf(a['id']) == id).map((a) => '${a['code']} ${a['name']}').firstOrNull ?? 'Not chosen';
        String bank(String? id) => banks.where((a) => hexOf(a['id']) == id).map((a) => '${a['name']}').firstOrNull ?? 'Not chosen';
        Future<void> choose(int kind, String key, String title, List<(String, String)> options, String? now) async {
          final v = await pickWord(context, title: title, options: options);
          if (v == null) return;
          s.sync.act('mapping', 'set', MappingSet(kind: Int64(kind), key: key, target: bytesOf(v)), what: 'Chose the account for $title', local: (l) => l.put('mapping', {'kind': kind, 'key': key, 'target': bytesOf(v), 'updated': _now()}));
        }

        final income = [for (final a in accounts) if (a['type'] == 3) (hexOf(a['id']), '${a['code']} ${a['name']}')];
        final expense = [for (final a in accounts) if (a['type'] == 4 || a['code'] == '1300') (hexOf(a['id']), '${a['code']} ${a['name']}')];
        final payable = [for (final a in accounts) if (a['type'] == 1) (hexOf(a['id']), '${a['code']} ${a['name']}')];
        final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
        const methodNames_ = ['Cash', 'M-Pesa', 'Bank deposit', 'Cheque', 'Card', 'Other'];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Explain('Each kind of money has an account in the books: a fee line adds to an income account, an expense category to a spending account, and a way of paying goes into a money account. Change an account here and only new entries follow it.'),
          Group(title: 'Fee lines and their income', top: 8, empty: 'No fee lines yet.', children: [for (final n in feeNames) Item(icon: Icons.account_balance_wallet_outlined, title: n, meta: target(0, n) == null ? 'By its name (tuition, boarding, transport ...)' : account(target(0, n)), chevron: can, onTap: can ? () => choose(0, n, 'Income account of "$n"', income, target(0, n)) : null)]),
          Group(title: 'Expense categories and their spending', top: 18, children: [for (final c in cats) Item(icon: Icons.tag, title: '${c['name']}', meta: account(target(1, hexOf(c['id']))), chevron: can, onTap: can ? () => choose(1, hexOf(c['id']), 'Account of "${c['name']}"', expense, target(1, hexOf(c['id']))) : null)]),
          Group(title: 'Ways of paying and where the money goes', top: 18, children: [for (var m = 0; m < 6; m++) Item(icon: Icons.payments_outlined, title: methodNames_[m], meta: bank(target(2, '$m')), chevron: can, onTap: can ? () => choose(2, '$m', 'Money account for ${methodNames_[m].toLowerCase()}', [for (final b in banks) (hexOf(b['id']), '${b['name']}')], target(2, '$m')) : null)]),
          Group(title: 'What is owed to each body (salary deductions)', top: 18, children: [for (final code in const ['paye', 'nssf', 'shif', 'housing']) Item(icon: Icons.account_balance_outlined, title: const {'paye': 'PAYE', 'nssf': 'NSSF', 'shif': 'SHIF', 'housing': 'Housing levy'}[code]!, meta: target(3, code) == null ? 'Its own account' : account(target(3, code)), chevron: can, onTap: can ? () => choose(3, code, 'Account of $code', payable, target(3, code)) : null)]),
        ]);
      },
    );
  }
}

// ---- limits ----

const _limitKinds = ['Expenses posted alone', 'Purchases approved', 'Refunds approved', 'Journals approved', 'Supplier payments and invoices', 'Awards approved'];

class LimitsTab extends StatelessWidget {
  const LimitsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), can = s.access.anywhere('fin_limits', 'set');
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'fin_limits', 'roles'},
      query: (db, s) => (db.select('SELECT l.*, r.name AS rname FROM fin_limits l JOIN roles r ON r.id = l.role ORDER BY l.kind, r.name'), db.select('SELECT id, name FROM roles WHERE enabled = 1 ORDER BY name')),
      builder: (context, d) {
        final (limits, roles) = d;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Explain('A limit is the most a role may approve or post alone. A role with no limit for a kind of thing has none. Someone with two roles has the higher limit. Above a person\'s limit, the thing is asked for and someone with a higher limit approves it.'),
          for (var k = 0; k < _limitKinds.length; k++)
            Group(
              title: _limitKinds[k],
              top: 14,
              empty: 'No limits: nobody is held back.',
              trailing: can ? tipButton('Set a limit', Icons.add, () => _set(context, k, roles)) : null,
              children: [for (final l in limits.where((l) => l['kind'] == k)) Item(icon: Icons.verified_user_outlined, title: '${l['rname']}', right: s.cash(l['amount'] as int?), chevron: can, onTap: can ? () => _edit(context, l) : null)],
            ),
        ]);
      },
    );
  }

  Future<void> _set(BuildContext context, int kind, List<Map<String, Object?>> roles) async {
    final s = School.of(context);
    final ok = await openForm(context, title: _limitKinds[kind], intro: 'The most this role may do alone. Zero means it may do none alone.', submit: 'Save', fields: [
      FieldSpec('role', 'Role', type: FieldType.select, required: true, value: hexOf(roles.first['id']), options: [for (final r in roles) (hexOf(r['id']), '${r['name']}')]),
      const FieldSpec('amount', 'Up to', type: FieldType.text, required: true, hint: 'An amount, or 0'),
    ], onSubmit: (v) async {
      final amount = centsFrom(v.text('amount')) ?? (v.text('amount') == '0' ? 0 : null);
      if (amount == null) throw ApiError(0, 'bad_args', 'Type an amount, or 0.');
      s.sync.act('fin_limits', 'set', FinLimitsSet(role: bytesOf(v.text('role')!), kind: Int64(kind), amount: Int64(amount)), what: 'Set a limit', local: (l) => l.put('fin_limits', {'role': bytesOf(v.text('role')!), 'kind': kind, 'amount': amount, 'updated': _now()}));
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> l) async {
    final s = School.of(context);
    final v = await pickWord(context, title: '${l['rname']}: ${s.cash(l['amount'] as int?)}', options: const [('change', 'Change the amount'), ('clear', 'Take the limit away')]);
    if (v == null || !context.mounted) return;
    if (v == 'clear') {
      s.sync.act('fin_limits', 'clear', FinLimitsClear(role: l['role'] as List<int>, kind: Int64(l['kind'] as int)), what: 'Took a limit away', local: (x) => x.remove('fin_limits', {'role': l['role'], 'kind': l['kind']}));
      return;
    }
    final ok = await openForm(context, title: 'Change the limit', submit: 'Save', fields: [FieldSpec('amount', 'Up to', required: true, value: plainMoney(l['amount'] as int))], onSubmit: (x) async {
      final amount = centsFrom(x.text('amount')) ?? (x.text('amount') == '0' ? 0 : null);
      if (amount == null) throw ApiError(0, 'bad_args', 'Type an amount, or 0.');
      s.sync.act('fin_limits', 'set', FinLimitsSet(role: l['role'] as List<int>, kind: Int64(l['kind'] as int), amount: Int64(amount)), what: 'Changed a limit', local: (y) => y.put('fin_limits', {...l, 'amount': amount}));
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }
}

// ---- numbering ----

const _numberKinds = ['Receipts', 'Payment vouchers', 'Orders', 'Supplier invoices', 'Supplier payments', 'Refunds', 'Transfers', 'Journals', 'Remittances'];

class NumbersTab extends StatelessWidget {
  const NumbersTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), can = s.access.anywhere('counters', 'set');
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'counters'},
      query: (db, s) => db.select('SELECT * FROM counters ORDER BY kind'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Every receipt, voucher, order and journal has a number the school gives it, with no gaps and no doubles. You may change the letters in front and move the next number up, never back.'),
        Group(title: 'Numbering', top: 8, children: [
          for (final r in rows)
            Item(icon: Icons.tag, title: _numberKinds[((r['kind'] as int?) ?? 0).clamp(0, 8)], meta: 'Next: ${r['prefix']}${'${r['next']}'.padLeft(5, '0')}', chevron: can, onTap: can ? () => _edit(context, r) : null),
        ]),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> r) async {
    final s = School.of(context);
    final ok = await openForm(context, title: _numberKinds[(r['kind'] as int).clamp(0, 8)], intro: 'The next number can go up, never back, so no number is given twice.', submit: 'Save', fields: [
      FieldSpec('prefix', 'Letters in front', max: 8, value: r['prefix']),
      FieldSpec('next', 'Next number', type: FieldType.number, required: true, value: '${r['next']}'),
    ], onSubmit: (v) async {
      final next = int.tryParse(v.text('next') ?? '');
      if (next == null || next < (r['next'] as int)) throw ApiError(0, 'bad_args', 'The next number cannot be less than ${r['next']}: numbers never go back.');
      s.sync.act('counters', 'set', CountersSet(kind: Int64(r['kind'] as int), prefix: v.text('prefix') ?? '', next: Int64(next)), what: 'Changed the numbering', local: (l) => l.put('counters', {...r, 'prefix': v.text('prefix') ?? '', 'next': next}));
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }
}

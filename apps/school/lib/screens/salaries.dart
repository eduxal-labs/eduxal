// Salaries, a tab of Finance with three tabs of its own: Staff (everyone who is paid, and their pay), Runs (a month's pay, made, approved and paid)
// and Advances (what staff asked for, and what is being taken back). The server holds every rule; this screen asks and says plainly what it answered.
// Amounts are typed in shillings and sent as whole cents.

import '../data/access.dart' show Access;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/photo.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'salaries_advances.dart';
import 'salaries_runs.dart';
import 'salary_data.dart';
import 'staff_pay.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

/// The tabs of Salaries this person may open.
List<(String, String)> salaryTabsOf(Access a) => [
  if (a.anywhere('pay', 'list')) ('staff', 'Staff'),
  if (a.anywhere('runs', 'list')) ('runs', 'Runs'),
  if (a.anywhere('advances', 'approve') || a.anywhere('advances', 'pay')) ('advances', 'Advances'),
];

class SalariesTab extends StatelessWidget {
  const SalariesTab({super.key, required this.sub, required this.onSub});
  final String sub;
  final ValueChanged<String> onSub;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final tabs = salaryTabsOf(s.access);
    if (tabs.isEmpty) {
      // Someone who handles no one else's pay: their own pay page is all there is.
      return Group(title: 'Salaries', top: 18, children: [
        Item(icon: Icons.receipt_long_outlined, title: 'My pay', meta: 'Your payslips and advances', chevron: true, onTap: () => go(context, const StaffPayPage())),
      ]);
    }
    final at = tabs.any((t) => t.$1 == sub) ? sub : tabs.first.$1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      Segments<String>(items: tabs, value: at, onChanged: onSub),
      TabBody(
        id: 'salary-$at',
        child: switch (at) {
          'runs' => const RunsTab(),
          'advances' => const AdvancesTab(),
          _ => StaffTab(onRuns: () => onSub('runs')),
        },
      ),
    ]);
  }
}

// ---------- Staff ----------

/// Everyone who is paid: name, job title, photo and pay (those with none first), a count, search, and a way to set the same pay for several.
class StaffTab extends StatefulWidget {
  const StaffTab({super.key, this.onRuns});
  final VoidCallback? onRuns;
  @override
  State<StaffTab> createState() => _StaffTabState();
}

class _StaffTabState extends State<StaffTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<StaffPay>>(
      tables: const {'staff', 'users', 'pay'},
      query: (db, s) => staffPay(db),
      builder: (context, all) {
        final set = all.where((p) => p.basic != null).length;
        final q = _q.trim().toLowerCase();
        final shown = q.isEmpty ? all : all.where((p) => p.name.toLowerCase().contains(q) || p.title.toLowerCase().contains(q)).toList();
        if (all.isEmpty) {
          return const EmptyPage(icon: Icons.groups_outlined, title: 'No staff yet', body: 'Add staff under People, then set what each of them is paid here.');
        }
        final canSet = s.access.anywhere('pay', 'set');
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text('$set of ${all.length} set', key: const Key('pay-count'), style: Ex.text(size: 14, weight: FontWeight.w600, color: set == all.length ? Tint.teal.fg : Tint.amber.fg))),
            if (set < all.length) const Pill('Not set first', tint: Tint.amber),
          ]),
          const SizedBox(height: 8),
          ManagedList<StaffPay>(
            id: 'staff-pay',
            what: 'people',
            search: ExSearchField(key: const Key('pay-search'), onChanged: (v) => setState(() => _q = v), hint: 'Search name or job title'),
            specs: [
              FilterSpec('title', 'Job title', [for (final t in {for (final p in all) p.title}.where((t) => t.isNotEmpty).toList()..sort()) (t, t)]),
              const FilterSpec('pay', 'Pay', [('set', 'Set'), ('none', 'Not set')]),
            ],
            rowsFor: (f) => [
              for (final p in shown)
                if ((f['title'] == null || p.title == f['title']) && (f['pay'] == null || (f['pay'] == 'set') == (p.basic != null))) p,
            ],
            keyOf: (p) => p.id,
            actions: [
              if (canSet && s.access.anywhere('pay', 'many'))
                BulkAction<StaffPay>(
                  icon: Icons.groups_outlined,
                  label: 'Same pay',
                  done: 'set',
                  batch: (rows) async {
                    return await go<bool>(context, BulkPayPage(people: rows, chosen: true)) == true ? bulkTold : bulkCancelled;
                  },
                ),
            ],
            builder: (context, rows, sel) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (canSet && s.access.anywhere('pay', 'many'))
                Group(title: 'Several at once', top: 18, children: [
                  Item(icon: Icons.groups_outlined, title: 'Set the same pay for several people', meta: 'For example everyone with one job title', chevron: true, onTap: () => go(context, BulkPayPage(people: all))),
                ]),
              Group(title: 'Staff and teachers', top: 18, children: [
                for (final p in rows)
                  SelectableItem(
                    id: p.id,
                    item: Item(
                      key: ValueKey('staff-${p.id}'),
                      icon: Icons.person_outline,
                      leading: UserPhoto(user: p.id, name: p.name, stamp: p.photo),
                      title: p.name,
                      meta: p.title,
                      right: p.basic == null ? 'Not set' : s.cash(p.basic),
                      rightTint: p.basic == null ? Tint.amber : Tint.ink,
                      onTap: () => go(context, PayPage(user: p.user, name: p.name)),
                    ),
                  ),
              ]),
            ]),
            empty: const Padding(padding: EdgeInsets.all(18), child: Text('No one matches.')),
          ),
        ]);
      },
    );
  }
}

/// The + of the Staff tab: choose a person (those with no pay first) and set their pay. It never asks for a month.
Future<void> pickStaff(BuildContext context) async {
  final s = School.of(context);
  final people = staffPay(s.db);
  if (people.isEmpty) {
    await inform(context, title: 'No staff to pay', body: 'Add staff under People first. Then set what each of them is paid here.');
    return;
  }
  if (!context.mounted) return;
  final who = await openSheet<StaffPay>(
    context,
    title: 'Set pay for',
    builder: (c) => _PickStaff(people: people, self: s.me),
  );
  if (who == null || !context.mounted) return;
  go(context, PayEditorPage(user: who.user, name: who.name));
}

class _PickStaff extends StatefulWidget {
  const _PickStaff({required this.people, required this.self});
  final List<StaffPay> people;
  final String self;
  @override
  State<_PickStaff> createState() => _PickStaffState();
}

class _PickStaffState extends State<_PickStaff> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final shown = [for (final p in widget.people) if (q.isEmpty || p.name.toLowerCase().contains(q) || p.title.toLowerCase().contains(q)) p];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ExSearchField(autofocus: isWide(context), onChanged: (v) => setState(() => _q = v), hint: 'Name or job title'),
      const SizedBox(height: 10),
      for (final p in shown)
        Item(
          key: ValueKey('pick-${p.id}'),
          icon: Icons.person_outline,
          leading: UserPhoto(user: p.id, name: p.name, stamp: p.photo, size: 34),
          title: p.name,
          meta: '${p.title}${p.basic == null ? ' · Not set' : ''}',
          right: p.basic == null ? null : School.of(context).cash(p.basic),
          onTap: () => Navigator.of(context).pop(p),
        ),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('No one matches.', style: Ex.text(size: 14, color: kMuted))),
    ]);
  }
}

// ---------- the same pay for several people ----------

/// Choose people (or everyone with one job title, or everyone not set yet) and give them all the same basic pay. Their allowances and deductions stay as they are.
class BulkPayPage extends StatefulWidget {
  const BulkPayPage({super.key, required this.people, this.chosen = false});
  final List<StaffPay> people;

  /// They were chosen in the list already: all of them start chosen (but nobody sets their own pay).
  final bool chosen;
  @override
  State<BulkPayPage> createState() => _BulkPayPageState();
}

class _BulkPayPageState extends State<BulkPayPage> {
  final _chosen = <String>{};
  final _amount = TextEditingController();
  String? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.chosen) return;
    final s = School.of(context);
    final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int? ?? 0) == 1;
    _chosen.addAll([for (final p in widget.people) if (relaxed || p.id != s.me) p.id]);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  List<String> get _titles => ({for (final p in widget.people) if (p.title.isNotEmpty) p.title}.toList()..sort());

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int? ?? 0) == 1;
    // Nobody sets their own pay (unless the school allows one person every step): they are left out of the list.
    final people = [for (final p in widget.people) if (relaxed || p.id != s.me) p];
    return AreaPage(
      title: 'Same pay for several',
      subtitle: 'Basic pay each month',
      action: _chosen.isEmpty ? null : 'Set pay for ${people_(_chosen.length)}',
      asFab: false,
      onAction: _save,
      children: [
        Group(title: 'Choose', top: 18, children: [
          Item(key: const Key('bulk-notset'), icon: Icons.warning_amber_rounded, tint: Tint.amber, title: 'Everyone with no pay set', meta: people_(people.where((p) => p.basic == null).length), onTap: () => setState(() => _chosen..clear()..addAll(people.where((p) => p.basic == null).map((p) => p.id)))),
          for (final t in _titles) Item(key: Key('bulk-title-$t'), icon: Icons.badge_outlined, title: 'Everyone titled $t', meta: people_(people.where((p) => p.title == t).length), onTap: () => setState(() => _chosen..clear()..addAll(people.where((p) => p.title == t).map((p) => p.id)))),
          Item(key: const Key('bulk-all'), icon: Icons.select_all, title: 'Everyone', meta: people_(people.length), onTap: () => setState(() => _chosen..clear()..addAll(people.map((p) => p.id)))),
        ]),
        const SizedBox(height: 14),
        ExTextField(key: const Key('bulk-amount'), controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Basic pay each month', prefix: s.currency).copyWith(errorText: _error), onChanged: (_) => setState(() => _error = null)),
        Group(title: '${_chosen.length} chosen', top: 18, children: [
          for (final p in people)
            Item(
              key: ValueKey('bulk-${p.id}'),
              icon: _chosen.contains(p.id) ? Icons.check_box : Icons.check_box_outline_blank,
              leading: userFace(p.id, p.name),
              tint: _chosen.contains(p.id) ? Tint.teal : Tint.ink,
              title: p.name,
              meta: '${p.title} · ${p.basic == null ? 'Not set' : s.cash(p.basic)}',
              onTap: () => setState(() => _chosen.contains(p.id) ? _chosen.remove(p.id) : _chosen.add(p.id)),
            ),
        ]),
        if (!relaxed) const Padding(padding: EdgeInsets.only(top: 14), child: Note('Your own pay is not in this list: someone else sets it.', tint: Tint.muted)),
      ],
    );
  }

  String people_(int n) => people(n);

  void _save() {
    final s = School.of(context);
    final cents = centsOf(_amount.text);
    if (cents == null || cents < 1) return setState(() => _error = 'Type an amount above zero.');
    if (_chosen.isEmpty) return setState(() => _error = 'Choose at least one person.');
    final users = [for (final id in _chosen) bytesOf(id)];
    s.sync.act('pay', 'many', PayMany(users: users, basic: Int64(cents)), what: 'Set the same pay for ${people(users.length)}', local: (l) {
      for (final u in users) {
        l.put('pay', {'user': u, 'basic': cents, 'staff': s.meBytes, 'updated': _now()});
      }
    });
    done('Pay set for ${people(users.length)}.', offline: !s.sync.online);
    Navigator.of(context).maybePop(true);
  }
}

// ---------- one person's pay ----------

typedef PayData = ({Map<String, Object?>? pay, List<Map<String, Object?>> lines, List<Map<String, Object?>> charges, List<Map<String, Object?>> advances, List<Map<String, Object?>> slips, Map<String, Object?>? staff});

const payTables = {'pay', 'adjusts', 'charges', 'advances', 'payslips', 'runs', 'staff'};

PayData readPay(Db db, List<int> user) => (
  pay: db.first('SELECT * FROM pay WHERE user = ?', [user]),
  lines: db.select('SELECT * FROM adjusts WHERE user = ? ORDER BY kind, name', [user]),
  charges: db.select('SELECT c.*, r.status AS rstatus FROM charges c LEFT JOIN runs r ON r.id = c.run WHERE c.user = ? ORDER BY c.month DESC, c.created DESC', [user]),
  advances: db.select('SELECT * FROM advances WHERE user = ? ORDER BY created DESC', [user]),
  slips: db.select('SELECT p.*, r.month AS month, r.status AS rstatus FROM payslips p JOIN runs r ON r.id = p.run WHERE p.user = ? ORDER BY r.month DESC', [user]),
  staff: db.first('SELECT * FROM staff WHERE user = ?', [user]),
);

/// One person: basic pay, regular allowances and deductions, one-off charges, advances and what is left of them, and past payslips.
class PayPage extends StatelessWidget {
  const PayPage({super.key, required this.user, required this.name});
  final List<int> user;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canSet = s.access.anywhere('pay', 'set') || s.access.anywhere('pay', 'save');
    return SchoolWatch<PayData>(
      tables: payTables,
      query: (db, s) => readPay(db, user),
      builder: (context, d) {
        final basic = d.pay?['basic'] as int?;
        final left = d.staff != null && d.staff!['status'] == 2;
        return AreaPage(
          title: name,
          subtitle: [if (d.staff?['title'] != null) d.staff!['title'], if (left) 'Left the school'].join(' · '),
          action: canSet && !left ? (basic == null ? 'Set pay' : 'Change pay') : null,
          onAction: () => go(context, PayEditorPage(user: user, name: name)),
          children: payChildren(context, s, d, user, name),
        );
      },
    );
  }
}

/// The pay of one person without a page round it (a tab of the person's page): the same groups as [PayPage], and the button that sets it.
class PayDetails extends StatelessWidget {
  const PayDetails({super.key, required this.user, required this.name});
  final List<int> user;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canSet = s.access.anywhere('pay', 'set') || s.access.anywhere('pay', 'save');
    return SchoolWatch<PayData>(
      tables: payTables,
      query: (db, s) => readPay(db, user),
      builder: (context, d) {
        final basic = d.pay?['basic'] as int?;
        final left = d.staff != null && d.staff!['status'] == 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canSet && !left)
              Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)), onPressed: () => go(context, PayEditorPage(user: user, name: name)), icon: const Icon(Icons.edit_outlined, size: 18), label: Text(basic == null ? 'Set pay' : 'Change pay'))),
            ...payChildren(context, s, d, user, name),
          ],
        );
      },
    );
  }
}

/// The groups of one person's pay.
List<Widget> payChildren(BuildContext context, SchoolCtx s, PayData d, List<int> user, String name) {
  final canSet = s.access.anywhere('pay', 'set') || s.access.anywhere('pay', 'save');
  final canCharge = s.access.anywhere('charges', 'add');
  final basic = d.pay?['basic'] as int?;
  final add = d.lines.where((l) => l['kind'] == 0).toList(), cut = d.lines.where((l) => l['kind'] == 1).toList();
  int sum(List<Map<String, Object?>> rows) => rows.fold<int>(0, (t, l) => t + (l['amount'] as int));
  final net = (basic ?? 0) + sum(add) - sum(cut);
  final left = d.staff != null && d.staff!['status'] == 2;
  return [
    Group(title: 'Pay each month', top: 18, children: [
      Item(icon: Icons.payments_outlined, title: 'Basic pay', right: basic == null ? 'Not set' : s.cash(basic), rightTint: basic == null ? Tint.amber : Tint.ink, onTap: canSet && !left ? () => go(context, PayEditorPage(user: user, name: name)) : null),
      Item(icon: Icons.account_balance_wallet_outlined, tint: net > 0 ? Tint.teal : Tint.red, title: 'Pays out before charges and advances', right: s.cash(net)),
    ]),
    if (add.isNotEmpty) Group(title: 'Regular allowances', top: 18, children: [for (final l in add) Item(icon: Icons.add, tint: Tint.teal, title: '${l['name']}', right: s.cash(l['amount'] as int?))]),
    if (cut.isNotEmpty) Group(title: 'Regular deductions', top: 18, children: [for (final l in cut) Item(icon: Icons.remove_circle_outline, tint: Tint.amber, title: '${l['name']}', right: s.cash(l['amount'] as int?))]),
    Group(title: 'One-off charges', top: 18, children: [
      for (final c in d.charges)
        Item(
          icon: Icons.rule_outlined,
          tint: Tint.amber,
          title: '${c['reason']}',
          meta: '${monthName(c['month'] as int)} · ${chargeKind(c['kind'])} · ${c['run'] == null ? 'waiting for the run' : c['rstatus'] == 2 ? 'taken, paid' : c['rstatus'] == 1 ? 'taken, run approved' : 'on the draft run'}',
          right: s.cash(c['amount'] as int?),
          onTap: canCharge && (c['run'] == null || c['rstatus'] == 0) ? () => removeCharge(context, c) : null,
        ),
      if (canCharge && !left && basic != null) Item(icon: Icons.add, title: 'Add a one-off charge', onTap: () => addCharge(context, user, name)),
    ]),
    if (d.advances.isNotEmpty)
      Group(title: 'Advances', top: 18, children: [
        for (final a in d.advances)
          Item(
            icon: Icons.request_quote_outlined,
            tint: a['status'] == 3 || a['status'] == 4 ? Tint.muted : Tint.ink,
            title: '${s.cash(a['amount'] as int?)} · ${a['reason']}',
            meta: '${advanceState(a)} · over ${a['months']} months${a['status'] == 2 ? ' · ${s.cash(a['left'] as int?)} left to recover' : ''}',
            onTap: s.access.anywhere('advances', 'approve') || s.access.anywhere('advances', 'pay') ? () => go(context, AdvancePage(id: hexOf(a['id']))) : null,
          ),
      ]),
    if (d.slips.isNotEmpty)
      Group(title: 'Payslips', top: 18, children: [
        for (final p in d.slips)
          Item(
            icon: Icons.receipt_outlined,
            title: monthName(p['month'] as int),
            meta: '${runStep(p['rstatus'])}${p['rstatus'] == 2 && p['expense'] == null ? ' · not paid' : ''}',
            right: s.cash(p['net'] as int?),
            onTap: () => go(context, PayslipPage(run: p['run'] as List<int>, user: user, name: name)),
          ),
      ]),
    const Padding(padding: EdgeInsets.only(top: 14), child: Note('Eduxal records what was paid. It does not send money, and it works out no tax: allowances and deductions are what the school entered.')),
  ];
}

/// Basic pay, allowances and deductions in one step.
class PayEditorPage extends StatefulWidget {
  const PayEditorPage({super.key, required this.user, required this.name});
  final List<int> user;
  final String name;
  @override
  State<PayEditorPage> createState() => _PayEditorPageState();
}

class _Line {
  _Line(this.kind, String name, String amount) : name = TextEditingController(text: name), amount = TextEditingController(text: amount);
  int kind;
  final TextEditingController name;
  final TextEditingController amount;
}

class _PayEditorPageState extends State<PayEditorPage> {
  final _basic = TextEditingController();
  final _note = TextEditingController();
  final _lines = <_Line>[];
  String? _error;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final pay = s.db.first('SELECT * FROM pay WHERE user = ?', [widget.user]);
    _basic.text = typedCash(pay?['basic'] as int?);
    _note.text = (pay?['note'] as String?) ?? '';
    for (final l in s.db.select('SELECT * FROM adjusts WHERE user = ? ORDER BY kind, name', [widget.user])) {
      _lines.add(_Line(l['kind'] as int, l['name'] as String, typedCash(l['amount'] as int?)));
    }
  }

  @override
  void dispose() {
    _basic.dispose();
    _note.dispose();
    for (final l in _lines) {
      l.name.dispose();
      l.amount.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return AreaPage(
      title: 'Pay for ${widget.name}',
      subtitle: 'Each month',
      action: 'Save',
      asFab: false,
      onAction: _save,
      children: [
        const SizedBox(height: 14),
        Text('Basic pay', style: Ex.text(size: 13, weight: FontWeight.w600, color: kMuted)),
        const SizedBox(height: 6),
        ExTextField(key: const Key('pay-basic'), controller: _basic, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Basic pay each month', prefix: s.currency)),
        const SizedBox(height: 18),
        Text('Allowances (added) and deductions (taken off)', style: Ex.text(size: 13, weight: FontWeight.w600, color: kMuted)),
        const SizedBox(height: 6),
        for (final (i, l) in _lines.indexed)
          Container(
            key: ObjectKey(l),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kCardBorder)),
            child: Column(children: [
              Row(children: [
                Expanded(child: ExTextField(key: Key('line-name-$i'), controller: l.name, decoration: box(hint: 'Name, for example: Housing'))),
                Tip(icon: Icons.close, label: 'Remove line', size: 18, onPressed: () => setState(() => _lines.remove(l))),
              ]),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(children: [
                  SizedBox(
                    width: 140,
                    child: ExSelect<int>(label: 'Kind', showLabel: false, value: l.kind, choices: const [ExChoice(0, 'Adds'), ExChoice(1, 'Takes off')], onChanged: (v) => setState(() => l.kind = v ?? 0)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: ExTextField(key: Key('line-amount-$i'), controller: l.amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount', prefix: s.currency))),
                ]),
              ),
            ]),
          ),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(key: const Key('add-line'), onPressed: () => setState(() => _lines.add(_Line(0, '', ''))), icon: const Icon(Icons.add), label: const Text('Add a line'))),
        const SizedBox(height: 8),
        ExTextField(controller: _note, decoration: box(hint: 'Note (optional)'), maxLength: 200),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
        const SizedBox(height: 10),
        const Note('Eduxal works out no tax: enter what the school takes off. Saving replaces the person\'s lines with these.'),
      ],
    );
  }

  void _save() {
    final s = School.of(context);
    final basic = centsOf(_basic.text);
    if (basic == null || basic < 1) return setState(() => _error = 'Type a basic pay above zero.');
    final lines = <PaySave_LinesItem>[];
    var plus = 0, minus = 0;
    for (final l in _lines) {
      final name = l.name.text.trim(), amountText = l.amount.text.trim();
      if (name.isEmpty && amountText.isEmpty) continue;
      final amount = centsOf(amountText);
      if (name.isEmpty) return setState(() => _error = 'Give each line a name.');
      if (amount == null || amount < 1) return setState(() => _error = '"$name" needs an amount above zero.');
      lines.add(PaySave_LinesItem(kind: Int64(l.kind), name: name, amount: Int64(amount)));
      l.kind == 0 ? plus += amount : minus += amount;
    }
    if (minus >= basic + plus) return setState(() => _error = 'The deductions are as much as the pay. Check the amounts.');
    final user = widget.user;
    s.sync.act(
      'pay',
      'save',
      PaySave(user: user, basic: Int64(basic), note: _note.text.trim().isEmpty ? null : _note.text.trim(), lines: lines),
      what: 'Set pay for ${widget.name}',
      local: (l) {
        l.put('pay', {'user': user, 'basic': basic, 'note': _note.text.trim().isEmpty ? null : _note.text.trim(), 'staff': s.meBytes, 'updated': _now()});
        l.remove('adjusts', {'user': user});
        for (final x in lines) {
          l.put('adjusts', {'id': newId(), 'user': user, 'kind': x.kind.toInt(), 'name': x.name, 'amount': x.amount.toInt(), 'created': _now()});
        }
      },
    );
    done('Pay saved.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

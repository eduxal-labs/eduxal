// Finance > Periods: the financial year (it may differ from the school year), the terms and the months: open, closed, and reopened with who and why. Before
// anything is closed a list says what is still open (money not given to a student, entries not approved, accounts not reconciled). A school that starts
// here in the middle of its life enters its opening balances once. Closing a year carries the result into the accumulated fund and the balances forward.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'finance_more.dart' show reopenPeriod;
import 'fin_accounts.dart' show JournalEditor;
import 'fin_kit.dart';
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;

class FinPeriods extends StatelessWidget {
  const FinPeriods({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return Subs(
      start: start,
      items: [
        ('months', 'Months'),
        if (a.anywhere('fyears', 'list')) ('years', 'Years'),
        if (a.anywhere('journals', 'opening')) ('opening', 'Opening'),
      ],
      top: (context, key) => ActionBar(actions: [
        if (key == 'months') ('Close a month or term', Icons.lock_outline, a.anywhere('closings', 'close') ? () => closeWithChecklist(context) : null, true),
        if (key == 'years') ('Add a financial year', Icons.add, a.anywhere('fyears', 'add') ? () => addYear(context) : null, true),
      ]),
      build: (context, key) => switch (key) {
        'years' => const YearsTab(),
        'opening' => const OpeningTab(),
        _ => const MonthsTab(),
      },
    );
  }
}

// ---- months and terms ----

class MonthsTab extends StatelessWidget {
  const MonthsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), canReopen = s.access.anywhere('closings', 'reopen');
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'closings', 'terms', 'users'},
      query: (db, s) => db.select('SELECT c.*, t.name AS tname, u.name AS cname FROM closings c LEFT JOIN terms t ON t.id = c.term LEFT JOIN users u ON u.id = c.closer ORDER BY c.closed DESC'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Closing a month or a term says its books are checked. After that nothing can be posted into it, here or from any other device, until someone with the permission to reopen it does, and says why.'),
        if (rows.isEmpty)
          const EmptyPage(icon: Icons.lock_outline, title: 'Nothing is closed yet', body: 'Close a month when its books are checked. Nothing can be posted in it after.')
        else
          Group(title: 'Periods', top: 8, children: [
            for (final c in rows)
              Item(
                icon: c['reopened'] == null ? Icons.lock_outline : Icons.history,
                tint: c['reopened'] == null ? Tint.ink : Tint.muted,
                title: c['kind'] == 0 ? '${c['tname'] ?? 'Term'}' : monthName((c['month'] as int?) ?? 0),
                meta: c['reopened'] == null ? 'Closed ${when(c['closed'] as int?)}${c['cname'] == null ? '' : ' by ${c['cname']}'}' : 'Reopened ${when(c['reopened'] as int?)} by ${userName(s.db, c['reopener'])} · ${c['reason'] ?? ''}',
                action: c['reopened'] == null && canReopen ? 'Reopen' : null,
                onAction: () => reopenPeriod(context, c),
              ),
          ]),
      ]),
    );
  }
}

/// What is still open in a month or a term, before it is closed.
Future<void> closeWithChecklist(BuildContext context) async {
  final s = School.of(context);
  final now = DateTime.now();
  final months = [for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i)].map((d) => d.year * 100 + d.month).toList();
  final terms = s.db.select('SELECT id, name, starts, ends FROM terms ORDER BY starts DESC');
  final id = newId();
  final ok = await openForm(
    context,
    title: 'Close a month or term',
    intro: 'The school checks what is still open first. After closing, nothing can be posted in it until it is reopened.',
    submit: 'Close',
    fields: [FieldSpec('what', 'Close a', type: FieldType.select, required: true, value: 'm:${months.first}', options: [for (final m in months) ('m:$m', monthName(m)), for (final t in terms) ('t:${hexOf(t['id'])}', '${t['name']}')])],
    onSubmit: (v) async {
      final w = v.text('what')!, month = w.startsWith('m:');
      int from, to;
      String name;
      if (month) {
        final m = int.parse(w.substring(2));
        from = DateTime.utc(m ~/ 100, m % 100, 1).millisecondsSinceEpoch;
        to = DateTime.utc(m ~/ 100, m % 100 + 1, 0).millisecondsSinceEpoch;
        name = monthName(m);
      } else {
        final t = terms.firstWhere((t) => hexOf(t['id']) == w.substring(2));
        from = _midnight(t['starts'] as int);
        to = _midnight(t['ends'] as int);
        name = '${t['name']}';
      }
      var unchecked = '';
      if (s.access.anywhere('ledger', 'view')) {
        List<Map<String, Object?>>? open;
        try {
          open = asRows((await Books.get(s.id, 'checklist', {'from': from, 'to': to}))['open']);
        } catch (_) {
          // No connection: what is still open cannot be asked for. The question below says so.
        }
        if (open == null) unchecked = '\n\nThere is no connection, so what is still open in it could not be checked.';
        if (open != null && open.isNotEmpty) {
          final list = open.map((i) => '${asInt(i['count'])} · ${i['label']}').join('\n');
          if (!context.mounted || !await sure(context, title: 'Some things are still open', body: '$name is not ready:\n$list\n\nClose it anyway?', yes: 'Close anyway', danger: true)) throw ApiError(0, 'cancelled', 'Not closed.');
        }
      }
      if (!context.mounted || !await sure(context, title: 'Close $name?', body: 'Nothing new can be posted in $name after this. Only someone who may reopen a period can open it again, and they must say why.$unchecked', yes: 'Close', danger: true)) throw ApiError(0, 'cancelled', 'Not closed.');
      s.sync.act('closings', 'close', ClosingsClose(id: id, kind: Int64(month ? 1 : 0), term: month ? null : bytesOf(w.substring(2)), month: month ? Int64(int.parse(w.substring(2))) : null), what: 'Closed $name', local: (l) => l.put('closings', {'id': id, 'kind': month ? 1 : 0, 'term': month ? null : bytesOf(w.substring(2)), 'month': month ? int.parse(w.substring(2)) : null, 'closed': _now(), 'closer': s.meBytes}));
    },
  );
  if (ok) done('Closed.', offline: !s.sync.online);
}

// ---- financial years ----

Future<void> addYear(BuildContext context) async {
  final s = School.of(context);
  final startMonth = (s.db.value('SELECT yearstart FROM finrules LIMIT 1') as int?) ?? 1, now = DateTime.now();
  final y = now.month >= startMonth ? now.year : now.year - 1;
  final ok = await openForm(
    context,
    title: 'Add a financial year',
    intro: 'The financial year may differ from the school year (a year from July to June, for example). It carries the result of the year into the accumulated fund when it is closed.',
    submit: 'Add',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 40, value: startMonth == 1 ? '$y' : '$y/${(y + 1) % 100}'),
      FieldSpec('starts', 'First day', type: FieldType.date, required: true, value: dayOfMs(DateTime(y, startMonth, 1))),
      FieldSpec('ends', 'Last day', type: FieldType.date, required: true, value: dayOfMs(DateTime(y + 1, startMonth, 0))),
    ],
    onSubmit: (v) async {
      final id = newId();
      s.sync.act('fyears', 'add', FyearsAdd(id: id, name: v.text('name')!, starts: Int64(v.ms('starts')!), ends: Int64(v.ms('ends')!)), what: 'Added the financial year ${v.text('name')}', local: (l) => l.put('fyears', {'id': id, 'name': v.text('name'), 'starts': v.ms('starts'), 'ends': v.ms('ends')}));
    },
  );
  if (ok) done('Added.', offline: !s.sync.online);
}

class YearsTab extends StatelessWidget {
  const YearsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'fyears', 'users'},
      query: (db, s) => db.select('SELECT y.*, u.name AS cname FROM fyears y LEFT JOIN users u ON u.id = y.closer ORDER BY y.starts DESC'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('A financial year runs from a first day to a last day. Closing it moves what was taken in and spent into the accumulated fund (the part of the school\'s worth that belongs to it) and carries every other balance forward unchanged.'),
        if (rows.isEmpty)
          const EmptyPage(icon: Icons.event_outlined, title: 'No financial years yet', body: 'Add the year the books run on. The school year may be different.')
        else
          Group(title: 'Financial years', top: 8, children: [
            for (final y in rows)
              Item(
                icon: y['closed'] != null ? Icons.lock_outline : Icons.event_outlined,
                tint: y['closed'] != null ? Tint.ink : Tint.teal,
                title: '${y['name']}',
                meta: '${dayText(y['starts'] as int?)} to ${dayText(y['ends'] as int?)} · ${y['closed'] != null ? 'closed ${when(y['closed'] as int?)}${y['cname'] == null ? '' : ' by ${y['cname']}'}' : 'open'}${y['reopened'] != null && y['closed'] == null ? ' · reopened: ${y['reason'] ?? ''}' : ''}',
                action: y['closed'] == null && a.anywhere('fyears', 'close') ? 'Close' : (y['closed'] != null && a.anywhere('fyears', 'reopen') ? 'Reopen' : null),
                onAction: () => y['closed'] == null ? closeYear(context, y) : reopenYear(context, y),
              ),
          ]),
      ]),
    );
  }
}

Future<void> closeYear(BuildContext context, Map<String, Object?> y) async {
  final s = School.of(context);
  var note = '';
  if (s.access.anywhere('ledger', 'view')) {
    try {
      final d = await Books.get(s.id, 'checklist', {'from': y['starts'], 'to': y['ends']});
      final open = asRows(d['open']);
      if (open.isNotEmpty) note = '\n\nStill open:\n${open.map((i) => '${asInt(i['count'])} · ${i['label']}').join('\n')}';
    } catch (_) {}
  }
  if (!context.mounted || !await sure(context, title: 'Close ${y['name']}?', body: 'Nothing can be posted in ${y['name']} after this. What was taken in and spent goes into the accumulated fund, and every other balance carries forward unchanged.$note', yes: 'Close the year', danger: true)) return;
  s.sync.act('fyears', 'close', FyearsClose(id: y['id'] as List<int>, journal: newId()), what: 'Closed the financial year ${y['name']}');
  done('Closing the year. The result is carried to the accumulated fund.', offline: !s.sync.online);
}

Future<void> reopenYear(BuildContext context, Map<String, Object?> y) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Reopen ${y['name']}', intro: 'The entry that carried the result to the fund is taken back. Say why; the reason is kept with your name and the time.', submit: 'Reopen', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('fyears', 'reopen', FyearsReopen(id: y['id'] as List<int>, reason: v.text('reason')!, reversal: newId()), what: 'Reopened the financial year ${y['name']}');
  });
  if (ok) done('Reopened.', offline: !s.sync.online);
}

// ---- opening balances ----

class OpeningTab extends StatelessWidget {
  const OpeningTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return BooksView(
      what: 'journals',
      query: const {'kind': 3, 'status': 1, 'limit': 5},
      builder: (context, d) {
        final done_ = asRows(d['journals']);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Explain('A school that starts using these books in the middle of its life enters what it already had: the balance of each account, what each student already owed and what is owed to each supplier. It is entered once, and it must balance.'),
          if (done_.isNotEmpty)
            Item(icon: Icons.check_circle_outline, tint: Tint.teal, title: 'Opening balances were entered', meta: '${dayText(asInt(done_.first['day']))} · ${s.cash(asInt(done_.first['total']))}')
          else
            EmptyPage(icon: Icons.account_balance_outlined, title: 'No opening balances', body: 'If the school has used another book until now, enter its balances here, once.', addIcon: Icons.add, addLabel: 'Enter opening balances', onAdd: s.access.anywhere('journals', 'opening') ? () => go(context, const JournalEditor(opening: true)) : null),
        ]);
      },
    );
  }
}

// One purchase, start to end: the request (lines with quantity and price, each may be linked to the stock item, book
// or equipment it becomes), the steps with who did them, and the next step this person may take. Finance and the
// plain Requests page both open it. The school holds every rule; refusals come back as a sentence.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import 'records_words.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'area_requests.dart' show requestAreas;
import 'finance_data.dart';
import 'fin_buy.dart' show QuotesPage, issueOrder;
import 'classes_ui.dart' show OptionTile;
import 'office_b_common.dart';

const _day = 86400000;
int _midnight(int ms) => (ms ~/ _day) * _day;
int _now() => DateTime.now().millisecondsSinceEpoch;

/// What a line becomes when it arrives (needs.kind).
const needKinds = [(0, 'Other'), (1, 'Food'), (2, 'Medicine'), (3, 'Book'), (4, 'Equipment')];
String needKind(Object? k) => needKinds.firstWhere((x) => x.$1 == k, orElse: () => needKinds.first).$2;

/// Quantities are kept in thousandths; show them as people write them: 2, 2.5.
String qty(Object? milli) {
  final v = ((milli as int?) ?? 0) / 1000;
  return v == v.roundToDouble() ? '${v.round()}' : v.toString();
}

/// The record a line is linked to, in words ("Rice · stock"), or null.
String? linkName(Db db, Map<String, Object?> need) {
  final kind = need['kind'];
  if (kind == 4) return 'A new equipment record is made when it arrives';
  final stock = need['stock'];
  if (stock == null) return null;
  if (kind == 3) {
    final b = db.value('SELECT title FROM books WHERE id = ?', [stock]);
    return b == null ? null : '$b · book';
  }
  final r = db.value('SELECT name FROM stock WHERE id = ?', [stock]);
  return r == null ? null : '$r · stock';
}

/// The things a line of this kind can be linked to: (hex id, name).
List<(String, String)> linkChoices(Db db, int kind) => switch (kind) {
  1 || 2 => [for (final r in db.select('SELECT id, name FROM stock WHERE archived = 0 ORDER BY name')) (hexOf(r['id']), r['name'] as String)],
  3 => [for (final r in db.select('SELECT id, title FROM books ORDER BY title')) (hexOf(r['id']), r['title'] as String)],
  _ => const [],
};

// ---------- a new request ----------

/// A new request: what for, the department and the first line. It opens next so more lines can be added.
/// From a part of the school ([area]) it starts with that part's usual kind and category, and remembers it.
Future<void> newPurchase(BuildContext context, {List<int>? department, String? area}) async {
  final s = School.of(context);
  final id = newId(), line = newId();
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final from = requestAreas[area];
  final usual = from == null ? null : cats.where((c) => c['name'] == from.category).firstOrNull;
  final ok = await openForm(
    context,
    title: 'New request',
    intro: 'Say what you need. You add more lines next.',
    submit: 'Create',
    fields: [
      const FieldSpec('title', 'For', required: true, max: 120, placeholder: 'For example: Lab chemicals'),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, value: department == null ? null : hexOf(department), options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      if (cats.isNotEmpty) FieldSpec('category', 'Category', type: FieldType.select, value: usual == null ? null : hexOf(usual['id']), options: [('', 'Other'), for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      wordField('item', 'First item', required: true, options: itemNamesByKind.values.expand((x) => x).toSet().toList(), used: used(s.db, 'needs', 'name')),
      FieldSpec('kind', 'It is', type: FieldType.select, value: '${from?.kind ?? 0}', options: [for (final k in needKinds) ('${k.$1}', k.$2)]),
      const FieldSpec('quantity', 'How many', type: FieldType.number, required: true, value: '1'),
      wordField('unit', 'Unit', required: true, value: 'each', options: ['each', ...stockUnits], used: used(s.db, 'needs', 'unit')),
      const FieldSpec('price', 'Price each', type: FieldType.money, required: true),
    ],
    onSubmit: (v) async {
      final price = centsOf(v.text('price'));
      final q = double.tryParse(v.text('quantity') ?? '');
      if (price == null || price < 1 || q == null || q <= 0) throw ApiError(0, 'bad_args', 'Type a price and how many.');
      final dep = v.text('department'), cat = v.text('category');
      final milli = (q * 1000).round();
      final kind = int.parse(v.text('kind') ?? '0');
      s.sync.act('purchases', 'create', PurchasesCreate(id: id, title: v.text('title')!, department: dep == null ? null : bytesOf(dep), category: cat == null ? null : bytesOf(cat), area: area), what: 'Started the request ${v.text('title')}',
          local: (l) => l.put('purchases', {'id': id, 'number': 0, 'title': v.text('title'), 'department': dep == null ? null : bytesOf(dep), 'category': cat == null ? null : bytesOf(cat), 'status': 0, 'requester': s.meBytes, 'area': area, 'total': (milli * price / 1000).round(), 'actual': 0, 'created': _now(), 'updated': _now()}));
      s.sync.act('needs', 'add', NeedsAdd(id: line, purchase: id, name: v.text('item')!, quantity: Int64(milli), unit: v.text('unit')!, price: Int64(price), kind: kind == 0 ? null : Int64(kind), position: Int64(1)), what: 'Added ${v.text('item')}',
          local: (l) => l.put('needs', {'id': line, 'purchase': id, 'name': v.text('item'), 'quantity': milli, 'unit': v.text('unit'), 'price': price, 'position': 1, 'got': 0, 'kind': kind == 0 ? null : kind}));
    },
  );
  if (!ok) return;
  done('Request started. Add lines, then send it.', offline: !s.sync.online);
  if (context.mounted) go(context, PurchasePage(id: hexOf(id)));
}

Future<void> _addLine(BuildContext context, List<int> pid, int position) async {
  final s = School.of(context);
  final line = newId();
  final ok = await openForm(context, title: 'Add line', submit: 'Add', fields: [
    wordField('item', 'Item', required: true, options: itemNamesByKind.values.expand((x) => x).toSet().toList(), used: used(s.db, 'needs', 'name')),
    FieldSpec('kind', 'It is', type: FieldType.select, value: '0', options: [for (final k in needKinds) ('${k.$1}', k.$2)]),
    const FieldSpec('quantity', 'How many', type: FieldType.number, required: true, value: '1'),
    wordField('unit', 'Unit', required: true, value: 'each', options: ['each', ...stockUnits], used: used(s.db, 'needs', 'unit')),
    const FieldSpec('price', 'Price each', type: FieldType.money, required: true),
  ], onSubmit: (v) async {
    final price = centsOf(v.text('price'));
    final q = double.tryParse(v.text('quantity') ?? '');
    if (price == null || price < 1 || q == null || q <= 0) throw ApiError(0, 'bad_args', 'Type a price and how many.');
    final milli = (q * 1000).round();
    final kind = int.parse(v.text('kind') ?? '0');
    s.sync.act('needs', 'add', NeedsAdd(id: line, purchase: pid, name: v.text('item')!, quantity: Int64(milli), unit: v.text('unit')!, price: Int64(price), kind: kind == 0 ? null : Int64(kind), position: Int64(position)), what: 'Added ${v.text('item')}',
        local: (l) => l.put('needs', {'id': line, 'purchase': pid, 'name': v.text('item'), 'quantity': milli, 'unit': v.text('unit'), 'price': price, 'position': position, 'got': 0, 'kind': kind == 0 ? null : kind}));
  });
  if (ok) done('Line added.', offline: !s.sync.online);
}

Future<void> _editLine(BuildContext context, Map<String, Object?> n) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Change line', submit: 'Save', fields: [
    wordField('item', 'Item', required: true, value: n['name'] as String?, options: itemNamesByKind.values.expand((x) => x).toSet().toList(), used: used(s.db, 'needs', 'name')),
    FieldSpec('kind', 'It is', type: FieldType.select, value: '${n['kind'] ?? 0}', options: [for (final k in needKinds) ('${k.$1}', k.$2)]),
    FieldSpec('quantity', 'How many', type: FieldType.number, required: true, value: qty(n['quantity'])),
    wordField('unit', 'Unit', required: true, value: n['unit'] as String?, options: ['each', ...stockUnits], used: used(s.db, 'needs', 'unit')),
    FieldSpec('price', 'Price each', type: FieldType.money, required: true, value: typedCash(n['price'] as int?)),
  ], onSubmit: (v) async {
    final price = centsOf(v.text('price'));
    final q = double.tryParse(v.text('quantity') ?? '');
    if (price == null || price < 1 || q == null || q <= 0) throw ApiError(0, 'bad_args', 'Type a price and how many.');
    final milli = (q * 1000).round();
    final kind = int.parse(v.text('kind') ?? '0');
    s.sync.act('needs', 'edit', NeedsEdit(id: n['id'] as List<int>, name: v.text('item')!, quantity: Int64(milli), unit: v.text('unit')!, price: Int64(price), kind: kind == 0 ? null : Int64(kind)), what: 'Changed ${v.text('item')}',
        local: (l) => upd(l, s.db, 'needs', {'id': n['id'], 'name': v.text('item'), 'quantity': milli, 'unit': v.text('unit'), 'price': price, 'kind': kind == 0 ? null : kind, if ((n['kind'] ?? 0) != kind) 'stock': null}));
  });
  if (ok) done('Line changed.', offline: !s.sync.online);
}

Future<void> _removeLine(BuildContext context, Map<String, Object?> n) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Remove ${n['name']}?', body: 'The line is taken off this request.', yes: 'Remove', danger: true)) return;
  s.sync.act('needs', 'remove', NeedsRemove(id: n['id'] as List<int>), what: 'Removed ${n['name']}', local: (l) => l.remove('needs', {'id': n['id']}));
  done('Line removed.', offline: !s.sync.online);
}

/// Choose the stock item or book a line becomes when it arrives (needs.link). Equipment needs no link.
Future<void> linkLine(BuildContext context, Map<String, Object?> n) async {
  final s = School.of(context);
  final kind = (n['kind'] as int?) ?? 0;
  final choices = linkChoices(s.db, kind);
  if (kind == 4) return toast('Equipment gets its own record when it arrives. Nothing to link.');
  if (choices.isEmpty || kind == 0) {
    return toast(kind == 0 ? 'Say what this line is first: food, medicine or a book.' : 'There is nothing to link to yet. Add it in Records first.');
  }
  final ok = await openForm(context, title: 'Link ${n['name']}', intro: kind == 3 ? 'Pick the book. Copies are added to it when they arrive.' : 'Pick the stock item. What arrives is added to it.', submit: 'Link', fields: [
    FieldSpec('to', kind == 3 ? 'Book' : 'Stock item', type: FieldType.select, required: true, value: n['stock'] == null ? null : hexOf(n['stock']), options: [('', 'No link'), ...choices]),
  ], onSubmit: (v) async {
    final to = v.text('to');
    s.sync.act('needs', 'link', NeedsLink(need: n['id'] as List<int>, stock: to == null ? null : bytesOf(to)), what: 'Linked ${n['name']}', local: (l) => upd(l, s.db, 'needs', {'id': n['id'], 'stock': to == null ? null : bytesOf(to)}));
  });
  if (ok) done('Linked.', offline: !s.sync.online);
}

// ---------- the lists of requests ----------

/// Approving or withdrawing a request, for the page and for several at once.
void approveRequestNow(SchoolCtx s, List<int> pid) => s.sync.act('purchases', 'approve', PurchasesApprove(id: pid), what: 'Approved', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 2, 'updated': _now()}));

void withdrawRequestNow(SchoolCtx s, Map<String, Object?> p) => s.sync.act('purchases', 'discard', PurchasesDiscard(id: p['id'] as List<int>), what: 'Withdrew the request ${p['title']}', local: (l) {
  l.remove('needs', {'purchase': p['id']});
  l.remove('purchases', {'id': p['id']});
});

/// A list of requests (purchases) with filters by step, department and part of the school, and bulk actions: approve (for those who may, never one's
/// own, with the total asked first) and withdraw drafts. [grouped] puts each step under its own heading, in the order work moves.
Widget requestsList(
  BuildContext context, {
  required String id,
  required List<Map<String, Object?>> rows,
  String title = 'Requests',
  double top = 18,
  Widget? trailing,
  bool grouped = false,
  bool showDepartment = false,
  Widget? empty,
}) {
  final s = School.of(context);
  final a = s.access;
  String meta(Map<String, Object?> p) => [
    if (grouped) ...[
      '${p['rname'] ?? ''}',
      if (requestAreas[p['area']] != null) requestAreas[p['area']]!.name,
      if (showDepartment) '${p['dname'] ?? 'No department'}',
    ] else ...[
      purchaseStep(p['status']),
      if (p['rname'] != null) '${p['rname']}',
    ],
    if (p['status'] == 3 && p['reason'] != null) '${p['reason']}',
  ].where((x) => x.isNotEmpty).join(' · ');
  final steps = {for (final p in rows) (p['status'] as int?) ?? 0}.toList()..sort();
  final areas = {for (final p in rows) if (requestAreas[p['area']] != null) '${p['area']}': requestAreas[p['area']]!.name};
  final deps = {for (final p in rows) if (p['department'] != null) hexOf(p['department']): '${p['dname'] ?? 'Department'}'};
  return ManagedList<Map<String, Object?>>(
    id: id,
    what: 'requests',
    specs: [
      FilterSpec('step', 'Step', [for (final st in steps) ('$st', purchaseStep(st))]),
      if (areas.length > 1) FilterSpec('area', 'Part of the school', [for (final e in areas.entries) (e.key, e.value)]),
      if (showDepartment && deps.length > 1) FilterSpec('dep', 'Department', [for (final e in deps.entries) (e.key, e.value)]),
    ],
    rowsFor: (f) => [
      for (final p in rows)
        if ((f['step'] == null || '${(p['status'] as int?) ?? 0}' == f['step']) &&
            (f['area'] == null || '${p['area']}' == f['area']) &&
            (f['dep'] == null || (p['department'] != null && hexOf(p['department']) == f['dep'])))
          p,
    ],
    keyOf: (p) => hexOf(p['id']),
    actions: [
      if (a.anywhere('purchases', 'approve'))
        BulkAction<Map<String, Object?>>(
          icon: Icons.check,
          label: 'Approve',
          done: 'approved',
          reason: (p) => p['status'] != 1 ? 'not waiting to be approved' : (p['requester'] != null && hexOf(p['requester']) == s.me ? 'you asked for it, someone else approves' : null),
          ask: BulkAsk(title: 'Approve these requests?', yes: 'Approve', names: (p) => '${p['title']}'),
          total: (rs) => s.cash(rs.fold<int>(0, (t, p) => t + ((p['total'] as int?) ?? 0))),
          run: (p) async {
            approveRequestNow(s, p['id'] as List<int>);
            return null;
          },
        ),
      if (a.anywhere('purchases', 'discard'))
        BulkAction<Map<String, Object?>>(
          icon: Icons.delete_outline,
          label: 'Withdraw',
          danger: true,
          done: 'withdrawn',
          reason: (p) => p['status'] != 0 ? 'only a draft can be withdrawn' : (p['requester'] != null && hexOf(p['requester']) == s.me ? null : 'it is not yours'),
          ask: BulkAsk(title: 'Withdraw these drafts?', yes: 'Withdraw', names: (p) => '${p['title']}'),
          run: (p) async {
            withdrawRequestNow(s, p);
            return null;
          },
        ),
    ],
    empty: empty,
    builder: (context, shown, sel) {
      Widget item(Map<String, Object?> p) => SelectableItem(
        id: hexOf(p['id']),
        item: Item(
          key: ValueKey('req-${hexOf(p['id'])}'),
          icon: Icons.assignment_outlined,
          tint: p['status'] == 3 ? Tint.red : p['status'] == 1 ? Tint.amber : Tint.ink,
          title: '${p['number'] == 0 ? 'New' : p['number']} · ${p['title']}',
          meta: meta(p),
          right: s.cash(p['total'] as int?),
          waiting: p['number'] == 0,
          onTap: () => go(context, PurchasePage(id: hexOf(p['id']))),
        ),
      );
      if (!grouped) return Group(title: title, top: top, trailing: trailing, children: [for (final p in shown) item(p)]);
      // The steps in the order work moves: waiting to be approved first, then waiting to be paid, then on their way.
      const order = [1, 2, 4, 5, 6, 0, 3, 7];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final st in order)
          if ([for (final p in shown) if (p['status'] == st) p] case final g when g.isNotEmpty) Group(title: '${purchaseStep(st)} · ${g.length}', top: top, children: [for (final p in g) item(p)]),
      ]);
    },
  );
}

// ---------- the purchase ----------

typedef _Data = ({Map<String, Object?>? p, List<Map<String, Object?>> lines, Map<String, String> who});

/// One purchase: its steps, lines and the next step this person may take.
class PurchasePage extends StatelessWidget {
  const PurchasePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_Data>(
      tables: const {'purchases', 'needs', 'deliveries', 'users', 'stock', 'books', 'departments'},
      query: (db, s) {
        final p = db.first('SELECT * FROM purchases WHERE id = ?', [bytesOf(id)]);
        final who = <String, String>{};
        if (p != null) {
          for (final k in const ['requester', 'approver', 'releaser', 'receiver', 'closer']) {
            final u = p[k];
            if (u != null) who[k] = (db.value('SELECT name FROM users WHERE id = ?', [u]) as String?) ?? 'Someone';
          }
        }
        return (p: p, lines: db.select('SELECT * FROM needs WHERE purchase = ? ORDER BY position', [bytesOf(id)]), who: who);
      },
      builder: (context, d) {
        final p = d.p;
        if (p == null) return const AreaPage(title: 'Request', children: [Note('This request is not here any more.')]);
        final status = p['status'] as int;
        final a = s.access;
        final pid = p['id'] as List<int>;
        final mine = p['requester'] != null && hexOf(p['requester']) == s.me;
        final draft = status == 0;
        void step(String key, GeneratedMessage msg, String what, int to, [Map<String, Object?> more = const {}]) =>
            s.sync.act('purchases', key, msg, what: what, local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': to, ...more, 'updated': _now()}));
        final canEditLines = draft && a.anywhere('needs', 'add');
        final dep = p['department'] == null ? null : s.db.value('SELECT name FROM departments WHERE id = ?', [p['department']]) as String?;
        String when_(String key, String at) => d.who[key] == null ? '' : '${d.who[key]} · ${when(p[at] as int?)}';
        return AreaPage(
          title: '${p['number'] == 0 ? 'New' : p['number']} · ${p['title']}',
          subtitle: '${purchaseStep(status)}${dep == null ? '' : ' · $dep'}',
          action: draft && d.lines.isNotEmpty && a.anywhere('purchases', 'submit') ? 'Send' : null,
          onAction: () => step('submit', PurchasesSubmit(id: pid), 'Sent the request', 1, {'requested': _now()}),
          asFab: false,
          tools: [
            if (draft && a.anywhere('purchases', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _editPurchase(context, p)),
            if (draft && a.anywhere('purchases', 'discard')) Tip(icon: Icons.delete_outline, label: 'Withdraw', onPressed: () => _withdraw(context, p)),
            if (status == 1 && a.anywhere('purchases', 'approve') && !mine) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => step('approve', PurchasesApprove(id: pid), 'Approved', 2)),
            if (status == 1 && a.anywhere('purchases', 'reject') && !mine) Tip(icon: Icons.close, label: 'Reject', onPressed: () => _reject(context, pid)),
            if (status <= 2 && a.anywhere('quotes', 'list')) Tip(icon: Icons.request_quote_outlined, label: 'Quotations', onPressed: () => go(context, QuotesPage(purchase: id))),
            if (status == 2 && a.anywhere('orders', 'issue')) Tip(icon: LucideIcons.shoppingCart, label: 'Order', onPressed: () => issueOrder(context, p)),
            if (status == 2 && a.anywhere('purchases', 'release')) Tip(icon: Icons.payments_outlined, label: 'Release', primary: true, onPressed: () => _release(context, pid)),
            if (status == 3 && a.anywhere('purchases', 'revise')) Tip(icon: Icons.edit_outlined, label: 'Revise', primary: true, onPressed: () => step('revise', PurchasesRevise(id: pid), 'Back to a draft', 0)),
            if ((status == 5 || status == 6) && a.anywhere('purchases', 'close')) Tip(icon: Icons.lock_outline, label: 'Close', primary: true, onPressed: () => _close(context, p)),
          ],
          children: [
            if (status == 3) Note('Refused: ${p['reason'] ?? 'no reason given'}. Tap Revise, change it and send it again.'),
            Group(title: 'Steps', top: 18, children: [
              Item(icon: Icons.edit_note, title: 'Asked by', meta: d.who['requester'] ?? 'Someone', right: p['requested'] == null ? 'Draft' : when(p['requested'] as int?)),
              if (p['approver'] != null) Item(icon: status == 3 ? Icons.close : Icons.check, tint: status == 3 ? Tint.red : Tint.teal, title: status == 3 ? 'Refused by' : 'Approved by', meta: when_('approver', 'approved')),
              if (p['releaser'] != null) Item(icon: Icons.payments_outlined, title: 'Paid out by', meta: when_('releaser', 'released'), right: s.cash(p['funds'] as int?)),
              if (p['receiver'] != null) Item(icon: Icons.checklist, title: 'Received by', meta: when_('receiver', 'received')),
              if (p['closer'] != null) Item(icon: Icons.lock_outline, title: 'Closed by', meta: '${when_('closer', 'closed')}${p['note'] == null ? '' : ' · ${p['note']}'}'),
            ]),
            if (d.lines.isEmpty && canEditLines)
              EmptyPage(icon: Icons.checklist, title: 'No lines yet', body: 'Add what you need, how many and the price of each.', addIcon: Icons.add, addLabel: 'Add line', onAdd: () => _addLine(context, pid, 1))
            else
              Group(title: 'Lines', top: 18, children: [
                for (final l in d.lines) _lineItem(context, s, l, status, a, canEditLines),
                if (canEditLines) Item(icon: Icons.add, title: 'Add line', onTap: () => _addLine(context, pid, d.lines.length + 1)),
              ]),
            Group(title: 'Total', top: 18, children: [
              Item(icon: Icons.description_outlined, title: 'Asked for', right: s.cash(p['total'] as int?)),
              if (p['funds'] != null) Item(icon: Icons.payments_outlined, title: 'Paid out', right: s.cash(p['funds'] as int?)),
              if ((p['actual'] as int? ?? 0) > 0) Item(icon: Icons.checklist, title: 'Cost on delivery', right: s.cash(p['actual'] as int?)),
            ]),
          ],
        );
      },
    );
  }

  Widget _lineItem(BuildContext context, SchoolCtx s, Map<String, Object?> l, int status, dynamic a, bool canEditLines) {
    final link = linkName(s.db, l);
    final got = (l['got'] as int?) ?? 0;
    final canReceive = (status == 4 || status == 5) && a.anywhere('deliveries', 'receive') && got < (l['quantity'] as int);
    final canLink = got == 0 && status < 4 && a.anywhere('needs', 'link') && ((l['kind'] as int?) ?? 0) != 0 && l['kind'] != 4;
    return Item(
      icon: Icons.checklist,
      title: '${l['name']} · ${qty(l['quantity'])} ${l['unit']}',
      meta: 'At ${s.cash(l['price'] as int?)}${(status >= 4) ? ' · received ${qty(got)}' : ''} · ${needKind(l['kind'])}${link == null ? '' : '\n$link'}',
      right: s.cash(((l['quantity'] as int) * (l['price'] as int) / 1000).round()),
      action: canReceive ? 'Receive' : (canLink && l['stock'] == null ? 'Link' : null),
      onAction: canReceive ? () => _receive(context, l) : () => linkLine(context, l),
      onTap: canEditLines ? () => _lineMenu(context, l, canLink) : (canLink ? () => linkLine(context, l) : null),
    );
  }

  Future<void> _lineMenu(BuildContext context, Map<String, Object?> l, bool canLink) async {
    final c = await openSheet<String>(context, title: '${l['name']}', builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OptionTile(title: 'Change', on: false, onTap: () => Navigator.of(c).pop('edit')),
      if (canLink) OptionTile(title: 'Link to a record', on: false, onTap: () => Navigator.of(c).pop('link')),
      OptionTile(title: 'Remove', on: false, onTap: () => Navigator.of(c).pop('remove')),
    ]));
    if (!context.mounted) return;
    switch (c) {
      case 'edit':
        await _editLine(context, l);
      case 'link':
        await linkLine(context, l);
      case 'remove':
        await _removeLine(context, l);
    }
  }

  Future<void> _editPurchase(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
    final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
    final ok = await openForm(context, title: 'Change request', submit: 'Save', fields: [
      FieldSpec('title', 'For', required: true, max: 120, value: p['title']),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, value: p['department'] == null ? '' : hexOf(p['department']), options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      if (cats.isNotEmpty) FieldSpec('category', 'Category', type: FieldType.select, value: p['category'] == null ? '' : hexOf(p['category']), options: [('', 'Other'), for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
    ], onSubmit: (v) async {
      final dep = v.text('department'), cat = v.text('category');
      s.sync.act('purchases', 'edit', PurchasesEdit(id: p['id'] as List<int>, title: v.text('title'), department: dep == null ? null : bytesOf(dep), category: cat == null ? null : bytesOf(cat)), what: 'Changed the request',
          local: (l) => upd(l, s.db, 'purchases', {'id': p['id'], 'title': v.text('title'), 'department': dep == null ? null : bytesOf(dep), 'category': cat == null ? null : bytesOf(cat), 'updated': _now()}));
    });
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _withdraw(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Withdraw this request?', body: 'The draft and its lines are removed.', yes: 'Withdraw', danger: true)) return;
    s.sync.act('purchases', 'discard', PurchasesDiscard(id: p['id'] as List<int>), what: 'Withdrew the request ${p['title']}', local: (l) {
      l.remove('needs', {'purchase': p['id']});
      l.remove('purchases', {'id': p['id']});
    });
    done('Withdrawn.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _reject(BuildContext context, List<int> pid) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Reject request', submit: 'Reject', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      s.sync.act('purchases', 'reject', PurchasesReject(id: pid, reason: v.text('reason')!), what: 'Rejected the request', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 3, 'reason': v.text('reason'), 'updated': _now()}));
    });
    if (ok) done('Rejected.', offline: !s.sync.online);
  }

  Future<void> _release(BuildContext context, List<int> pid) async {
    final s = School.of(context);
    final expense = newId();
    final ok = await openForm(context, title: 'Release funds', intro: 'This posts the expense for the whole amount, once.', submit: 'Release', fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '0', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ], onSubmit: (v) async {
      s.sync.act('purchases', 'release', PurchasesRelease(id: pid, expense: expense, method: Int64(int.parse(v.text('method') ?? '0')), reference: v.text('reference')), what: 'Released the funds', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 4, 'releaser': s.meBytes, 'released': _now(), 'updated': _now()}));
    });
    if (ok) done('Funds released.', offline: !s.sync.online);
  }

  Future<void> _receive(BuildContext context, Map<String, Object?> line) async {
    final s = School.of(context);
    final left = ((line['quantity'] as int) - (line['got'] as int? ?? 0)) / 1000;
    final delivery = newId();
    final ok = await openForm(context, title: 'Receive ${line['name']}', intro: '${qty((left * 1000).round())} ${line['unit']} still to come. A part delivery is fine.', submit: 'Receive', fields: [
      FieldSpec('quantity', 'How many came', type: FieldType.number, required: true, value: qty((left * 1000).round())),
      FieldSpec('price', 'Price each', type: FieldType.money, value: typedCash(line['price'] as int?)),
      const FieldSpec('note', 'Note', max: 200),
    ], onSubmit: (v) async {
      final q = double.tryParse(v.text('quantity') ?? '');
      if (q == null || q <= 0 || q > left + 1e-9) throw ApiError(0, 'bad_args', 'That is more than was bought.');
      final price = centsOf(v.text('price'));
      final milli = (q * 1000).round();
      s.sync.act('deliveries', 'receive', DeliveriesReceive(id: delivery, need: line['id'] as List<int>, quantity: Int64(milli), price: price == null ? null : Int64(price), day: Int64(_midnight(_now())), note: v.text('note')), what: 'Received ${line['name']}',
          local: (l) => upd(l, s.db, 'needs', {'id': line['id'], 'got': (line['got'] as int? ?? 0) + milli}));
    });
    if (ok) done('Received.', offline: !s.sync.online);
  }

  /// Closing says what really happened: short, or at another price. The school asks for a note then.
  Future<void> _close(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    final funds = (p['funds'] as int?) ?? 0, actual = (p['actual'] as int?) ?? 0;
    final diff = funds - actual;
    final part = p['status'] == 5;
    final intro = diff > 0
        ? 'It cost ${s.cash(diff)} less than was paid out. That money is taken back in the books.'
        : diff < 0
        ? 'It cost ${s.cash(-diff)} more than was paid out. Someone other than the person who asked must close it.'
        : part
        ? 'Not everything came. Say why you are closing it.'
        : 'Everything came at the price paid out.';
    final extra = newId();
    final ok = await openForm(context, title: 'Close request', intro: intro, submit: 'Close', fields: [
      FieldSpec('note', diff != 0 || part ? 'Why' : 'Note', required: diff != 0 || part, max: 300),
    ], onSubmit: (v) async {
      s.sync.act('purchases', 'close', PurchasesClose(id: p['id'] as List<int>, note: v.text('note'), expense: extra), what: 'Closed the request', local: (l) => upd(l, s.db, 'purchases', {'id': p['id'], 'status': 7, 'closer': s.meBytes, 'closed': _now(), 'note': v.text('note'), 'updated': _now()}));
    });
    if (ok) done('Closed.', offline: !s.sync.online);
  }
}

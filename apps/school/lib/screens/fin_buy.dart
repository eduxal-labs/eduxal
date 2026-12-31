// Finance > Procurement: the whole way on the existing purchases. A request (from a department or a person), quotations from several suppliers side by
// side with a price for each item and files, one chosen with a reason, a numbered purchase order (PDF, sent or shared), goods received in parts (as before:
// into stock or equipment), the supplier's invoice checked against the order and what came (differences are shown and need approval), and payment in parts.
// Suppliers have their contact, tax number, what they supply, payment details, statement, what is owed and history; possible doubles are pointed out.
// Small purchases may skip steps below the limits the school sets, and purchases made the old way keep working.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'department_work.dart' show DeptFiles, deptFilesOf;
import 'finance_data.dart';
import 'finance_requests.dart';
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'fin_spend.dart' show budgetOk;
import 'office_b_common.dart';
import 'purchases.dart' show PurchasePage, newPurchase, qty;

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;

class FinProcurement extends StatelessWidget {
  const FinProcurement({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<(int, int, int)>(
      tables: const {'purchases', 'sinvoices', 'orders'},
      query: (db, s) => ((db.value('SELECT count(*) FROM purchases WHERE status = 1') as int?) ?? 0, (db.value('SELECT count(*) FROM sinvoices WHERE status = 0') as int?) ?? 0, (db.value("SELECT count(*) FROM orders WHERE status = 0") as int?) ?? 0),
      builder: (context, c) {
        final (asked, waiting, ordered) = c;
        return Subs(
          start: start,
          items: [
            ('requests', asked > 0 ? 'Requests · $asked' : 'Requests'),
            if (a.anywhere('quotes', 'list')) ('quotes', 'Quotes'),
            if (a.anywhere('orders', 'list')) ('orders', ordered > 0 ? 'Orders · $ordered' : 'Orders'),
            if (a.anywhere('sinvoices', 'list')) ('invoices', waiting > 0 ? 'Invoices · $waiting' : 'Invoices'),
            if (a.anywhere('suppliers', 'list')) ('suppliers', 'Suppliers'),
          ],
          top: (context, key) => ActionBar(actions: [
            if (key == 'requests') ('New request', Icons.add, a.anywhere('purchases', 'create') ? () => newPurchase(context) : null, true),
            if (key == 'invoices') ('Enter an invoice', Icons.add, a.anywhere('sinvoices', 'enter') ? () => openInvoiceForm(context) : null, true),
            if (key == 'suppliers') ('Add a supplier', Icons.add, a.anywhere('suppliers', 'add') ? () => openSupplierForm(context) : null, true),
          ]),
          build: (context, key) => switch (key) {
            'quotes' => const QuotesTab(),
            'orders' => const OrdersTab(),
            'invoices' => const InvoicesTab(),
            'suppliers' => const SuppliersTab(),
            _ => const RequestsTab(),
          },
        );
      },
    );
  }
}

// ---- suppliers ----

Future<void> openSupplierForm(BuildContext context, {Map<String, Object?>? supplier, bool force = false}) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: supplier == null ? 'Add a supplier' : 'Change the supplier',
    submit: supplier == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 80, value: supplier?['name']),
      FieldSpec('contact', 'Contact person', max: 80, value: supplier?['contact']),
      FieldSpec('phone', 'Phone', type: FieldType.tel, max: 30, value: supplier?['phone']),
      FieldSpec('email', 'Email', type: FieldType.email, max: 80, value: supplier?['email']),
      FieldSpec('tax', 'Tax number (KRA PIN)', max: 40, value: supplier?['tax']),
      FieldSpec('supplies', 'What they supply', max: 200, value: supplier?['supplies']),
      FieldSpec('pay', 'How to pay them', hint: 'Bank and account, or the M-Pesa till or paybill', max: 300, type: FieldType.textarea, value: supplier?['pay']),
      FieldSpec('note', 'Note', max: 500, value: supplier?['note']),
    ],
    onSubmit: (v) async {
      final id = supplier == null ? newId() : supplier['id'] as List<int>;
      Future<void> send(bool force) async {
        if (supplier == null) {
          s.sync.act('suppliers', 'add', SuppliersAdd(id: id, name: v.text('name')!, contact: v.text('contact'), phone: v.text('phone'), email: v.text('email'), tax: v.text('tax'), supplies: v.text('supplies'), pay: v.text('pay'), note: v.text('note'), force: force), what: 'Added the supplier ${v.text('name')}', local: (l) => l.put('suppliers', {'id': id, 'name': v.text('name'), 'contact': v.text('contact'), 'phone': v.text('phone'), 'email': v.text('email'), 'tax': v.text('tax'), 'supplies': v.text('supplies'), 'pay': v.text('pay'), 'note': v.text('note'), 'closed': 0, 'created': _now(), 'updated': _now()}));
        } else {
          s.sync.act('suppliers', 'edit', SuppliersEdit(id: id, name: v.text('name')!, contact: v.text('contact'), phone: v.text('phone'), email: v.text('email'), tax: v.text('tax'), supplies: v.text('supplies'), pay: v.text('pay'), note: v.text('note'), force: force), what: 'Changed the supplier ${v.text('name')}');
        }
      }

      // A supplier that looks like one already there is pointed out (the same name, tax number or phone).
      final same = [
        for (final r in s.db.select('SELECT id, name, tax, phone FROM suppliers'))
          if (hexOf(r['id']) != (supplier == null ? '' : hexOf(supplier['id'])) &&
              (_norm('${r['name']}') == _norm(v.text('name')!) || (v.text('tax') != null && _norm('${r['tax'] ?? ''}') == _norm(v.text('tax')!)) || (v.text('phone') != null && _digits('${r['phone'] ?? ''}').length >= 7 && _digits('${r['phone'] ?? ''}').endsWith(_digits(v.text('phone')!).length >= 9 ? _digits(v.text('phone')!).substring(_digits(v.text('phone')!).length - 9) : _digits(v.text('phone')!)))))
            r,
      ];
      if (same.isNotEmpty && !await sure(context, title: 'Is this the same supplier?', body: '"${same.first['name']}" is already a supplier and looks the same (name, tax number or phone). Add this one anyway?', yes: 'Add anyway')) throw ApiError(0, 'cancelled', 'Not added: it looks like "${same.first['name']}".');
      await send(same.isNotEmpty);
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

String _norm(String t) => t.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
String _digits(String t) => t.replaceAll(RegExp(r'\D'), '');

class SuppliersTab extends StatelessWidget {
  const SuppliersTab({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<List<Map<String, Object?>>>(
    tables: const {'suppliers'},
    query: (db, s) => db.select('SELECT * FROM suppliers ORDER BY closed, name'),
    builder: (context, rows) => FinList(
      id: 'fin-suppliers',
      what: 'suppliers',
      rows: rows,
      hint: 'Name, what they supply or tax number',
      text: (r) => '${r['name']} ${r['supplies'] ?? ''} ${r['tax'] ?? ''} ${r['contact'] ?? ''}',
      specs: const [FilterSpec('state', 'State', [('open', 'Open'), ('closed', 'Closed')])],
      match: (r, f) => f['state'] == null || (f['state'] == 'closed') == (r['closed'] == 1),
      empty: const EmptyPage(icon: Icons.storefront_outlined, title: 'No suppliers yet', body: 'Keep each supplier\'s contact, tax number and payment details here, so orders and invoices name them.'),
      item: (context, r) => Item(icon: Icons.storefront_outlined, tint: r['closed'] == 1 ? Tint.muted : Tint.ink, title: '${r['name']}', meta: [if (r['supplies'] != null) '${r['supplies']}', if (r['phone'] != null) '${r['phone']}', if (r['closed'] == 1) 'closed'].join(' · '), chevron: true, onTap: () => openSupplierPage(context, hexOf(r['id']))),
    ),
  );
}

void openSupplierPage(BuildContext context, String id) => go(context, SupplierPage(id: id));

class SupplierPage extends StatelessWidget {
  const SupplierPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<(Map<String, Object?>?, int)>(
      tables: const {'suppliers', 'sinvoices', 'orders'},
      query: (db, s) => (db.first('SELECT * FROM suppliers WHERE id = ?', [bytesOf(id)]), (db.value('SELECT count(*) FROM sinvoices WHERE supplier = ?', [bytesOf(id)]) as int?) ?? 0),
      builder: (context, d) {
        final r = d.$1;
        if (r == null) return const DrillPage(title: 'Supplier', children: [Note('This supplier is not here.')]);
        return DrillPage(
          title: '${r['name']}',
          subtitle: 'Supplier${r['closed'] == 1 ? ' · closed' : ''}',
          actions: [
            if (a.anywhere('suppliers', 'edit')) tipButton('Change', Icons.edit_outlined, () => openSupplierForm(context, supplier: r)),
            if (a.anywhere('suppliers', r['closed'] == 1 ? 'reopen' : 'close')) tipButton(r['closed'] == 1 ? 'Open again' : 'Close', r['closed'] == 1 ? LucideIcons.lockOpen : Icons.lock_outline, () { s.sync.act('suppliers', r['closed'] == 1 ? 'reopen' : 'close', r['closed'] == 1 ? SuppliersReopen(id: r['id'] as List<int>) : SuppliersClose(id: r['id'] as List<int>), what: r['closed'] == 1 ? 'Opened the supplier again' : 'Closed the supplier', local: (l) => l.put('suppliers', {...r, 'closed': r['closed'] == 1 ? 0 : 1})); }),
          ],
          children: [
            Group(title: 'Details', top: 8, children: [
              if (r['contact'] != null) Item(icon: Icons.person_outline, title: '${r['contact']}', meta: 'Contact'),
              if (r['phone'] != null) Item(icon: Icons.call_outlined, title: '${r['phone']}'),
              if (r['email'] != null) Item(icon: Icons.mark_email_read_outlined, title: '${r['email']}'),
              if (r['tax'] != null) Item(icon: Icons.tag, title: '${r['tax']}', meta: 'Tax number'),
              if (r['supplies'] != null) Item(icon: Icons.inventory_2_outlined, title: '${r['supplies']}', meta: 'Supplies'),
              if (r['pay'] != null) Item(icon: Icons.payments_outlined, title: '${r['pay']}', meta: 'How to pay them'),
            ]),
            if (a.anywhere('ledger', 'view'))
              BooksView(what: 'supplier', query: {'id': id}, refresh: d.$2, builder: (context, d) {
                final invoices = asRows(d['invoices']), pays = asRows(d['payments']), orders = asRows(d['orders']);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: 14),
                  Figures(children: [Figure(label: 'Owed to them', value: c(asInt(d['owed'])), tint: asInt(d['owed']) > 0 ? Tint.amber : Tint.ink), Figure(label: 'Invoices', value: '${invoices.where((i) => asInt(i['status']) == 1 && i['reverses'] == null).length}'), Figure(label: 'Orders', value: '${orders.length}')]),
                  const SizedBox(height: 14),
                  Group(title: 'Invoices', top: 8, empty: 'No invoices yet.', children: [for (final i in invoices.take(30)) Item(icon: Icons.receipt_long_outlined, tint: asInt(i['status']) == 1 ? Tint.ink : Tint.amber, title: '${i['reverses'] != null ? 'Reversal ' : ''}${i['ref'] ?? 'Invoice ${i['number']}'} · ${c(asInt(i['total']))}', meta: '${dayText(asInt(i['day']))} · ${asInt(i['status']) == 0 ? 'waiting for approval' : asInt(i['status']) == 2 ? 'refused' : asInt(i['paid']) >= asInt(i['total']) ? 'paid' : '${c(asInt(i['paid']))} paid'}', chevron: true, onTap: () => openSupplierInvoice(context, '${i['id']}'))]),
                  Group(title: 'Payments to them', top: 18, empty: 'Nothing paid yet.', children: [for (final p in pays.take(30)) Item(icon: Icons.payments_outlined, title: '${p['reverses'] != null ? 'Reversal ' : ''}${c(asInt(p['amount']))}', meta: '${dayText(asInt(p['day']))} · ${methodNames[asInt(p['method']).clamp(0, 5)]}${p['reference'] != null ? ' · ${p['reference']}' : ''}')]),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)),
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('Statement as PDF'),
                      onPressed: () async {
                        final st = await Books.get(s.id, 'statement', {'supplier': id});
                        final head = await letterhead(context);
                        final rows = asRows(st['rows']);
                        final bytes = await tablePdf(head: head, title: 'Statement: ${r['name']}', subtitle: 'What the school owes ${r['name']}', heads: const ['Entry', 'Invoiced', 'Paid', 'Owed'], rows: [for (final x in rows) ['${dayText(asInt(x['day']))} ${x['memo']}', asInt(x['charge']) == 0 ? '' : c(asInt(x['charge'])), asInt(x['paid']) == 0 ? '' : c(asInt(x['paid'])), c(asInt(x['balance']))]], sums: ['Totals', c(asInt(st['charged'])), c(asInt(st['paid'])), c(asInt(st['closing']))]);
                        if (context.mounted) await saveFile(context, title: 'Save the statement', name: 'statement-${r['name']}.pdf', bytes: bytes, said: 'Statement saved as a PDF.');
                      },
                    ),
                  ),
                ]);
              }),
          ],
        );
      },
    );
  }
}

// ---- quotations ----

class QuotesTab extends StatelessWidget {
  const QuotesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'quotes', 'suppliers'},
      query: (db, s) => db.select('SELECT p.*, (SELECT count(*) FROM quotes q WHERE q.purchase = p.id) AS asked, (SELECT count(*) FROM quotes q WHERE q.purchase = p.id AND q.status >= 1) AS got, (SELECT count(*) FROM quotes q WHERE q.purchase = p.id AND q.status = 2) AS chosen FROM purchases p WHERE p.status IN (0, 1, 2) ORDER BY p.number DESC LIMIT 300'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Ask several suppliers for a price on each item of a request, put the prices side by side, and choose one, saying why. Small purchases below the school\'s limit can skip this.'),
        FinList(
          id: 'fin-quotes',
          what: 'requests',
          rows: rows,
          text: (p) => '${p['title']} ${p['number']}',
          empty: const EmptyPage(icon: Icons.request_quote_outlined, title: 'No requests to price', body: 'Quotations are asked for on a request that has not been ordered yet.'),
          item: (context, p) => Item(icon: Icons.request_quote_outlined, tint: p['chosen'] == 1 ? Tint.teal : Tint.ink, title: '${p['number'] == 0 ? 'New' : p['number']} · ${p['title']}', meta: '${purchaseStep(p['status'])} · ${p['asked']} asked, ${p['got']} with prices${p['chosen'] == 1 ? ' · one chosen' : ''}', right: s.cash(p['total'] as int?), chevron: true, onTap: () => go(context, QuotesPage(purchase: hexOf(p['id'])))),
        ),
      ]),
    );
  }
}

class QuotesPage extends StatelessWidget {
  const QuotesPage({super.key, required this.purchase});
  final String purchase;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'purchases', 'needs', 'quotes', 'quote_lines', 'suppliers', 'orders'},
      query: (db, s) {
        final p = db.first('SELECT * FROM purchases WHERE id = ?', [bytesOf(purchase)]);
        if (p == null) return null;
        return {...p, 'needs': db.select('SELECT * FROM needs WHERE purchase = ? ORDER BY position', [bytesOf(purchase)]), 'quotes': db.select('SELECT q.*, s.name AS sname FROM quotes q JOIN suppliers s ON s.id = q.supplier WHERE q.purchase = ? ORDER BY q.created', [bytesOf(purchase)]), 'lines': db.select('SELECT l.* FROM quote_lines l JOIN quotes q ON q.id = l.quote WHERE q.purchase = ?', [bytesOf(purchase)]), 'order': db.first('SELECT id FROM orders WHERE purchase = ? AND status < 2', [bytesOf(purchase)])};
      },
      builder: (context, p) {
        if (p == null) return const DrillPage(title: 'Quotations', children: [Note('This request is not here.')]);
        final needs = p['needs'] as List<Map<String, Object?>>, quotes = p['quotes'] as List<Map<String, Object?>>, lines = p['lines'] as List<Map<String, Object?>>;
        final open = (p['status'] as int) <= 2;
        int price(Map<String, Object?> q, Map<String, Object?> n) => (lines.firstWhere((l) => hexOf(l['quote']) == hexOf(q['id']) && hexOf(l['need']) == hexOf(n['id']), orElse: () => const {})['price'] as int?) ?? 0;
        int lineOf(Map<String, Object?> q, Map<String, Object?> n) => ((n['quantity'] as int) * price(q, n) / 1000).round();
        int total(Map<String, Object?> q) => needs.fold<int>(0, (t, n) => t + lineOf(q, n));
        final received = quotes.where((q) => (q['status'] as int) >= 1).toList();
        final cheapest = received.isEmpty ? null : received.map(total).reduce((x, y) => x < y ? x : y);
        return DrillPage(
          title: '${p['number']} · ${p['title']}',
          subtitle: 'Quotations',
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (open && a.anywhere('quotes', 'ask')) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.add, size: 18), label: const Text('Ask a supplier'), onPressed: () => askSupplier(context, p)),
              if ((p['status'] as int) == 2 && p['order'] == null && a.anywhere('orders', 'issue')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(LucideIcons.shoppingCart, size: 18), label: const Text('Order'), onPressed: () => issueOrder(context, p)),
              OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () => go(context, PurchasePage(id: hexOf(p['id']))), child: const Text('Open the request')),
            ]),
            const SizedBox(height: 14),
            if (received.isNotEmpty)
              FinTable(
                heads: ['Item', for (final q in received) '${q['sname']}'],
                wide: [for (var i = 1; i <= received.length; i++) i],
                rows: [for (final n in needs) ['${n['name']}\n${qty(n['quantity'])} ${n['unit']}', for (final q in received) c(lineOf(q, n))]],
                sums: ['Total', for (final q in received) c(total(q))],
              ),
            if (cheapest != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Lowest total: ${c(cheapest)}', style: Ex.text(size: 13, color: kMuted))),
            Group(title: 'Suppliers asked', top: 18, empty: 'No supplier has been asked yet.', children: [
              for (final q in quotes)
                Item(
                  icon: Icons.storefront_outlined,
                  tint: q['status'] == 2 ? Tint.teal : q['status'] == 3 ? Tint.muted : Tint.ink,
                  title: '${q['sname']}${(q['status'] as int) >= 1 ? ' · ${c(total(q))}' : ''}',
                  meta: ['Asked', 'Prices in', 'Chosen', 'Not chosen'][(q['status'] as int).clamp(0, 3)] + (q['reason'] != null ? ': ${q['reason']}' : '') + switch (deptFilesOf(q['files']).length) { 0 => '', 1 => ' · 1 file', final n => ' · $n files' },
                  trailing: open && (q['status'] as int) < 2 ? PopupMenuButton<String>(tooltip: 'More', icon: const Icon(LucideIcons.ellipsisVertical, size: 20), onSelected: (v) => _quoteMenu(context, v, p, q, needs), itemBuilder: (_) => [if (a.anywhere('quotes', 'receive')) const PopupMenuItem(value: 'prices', child: Text('Enter the prices')), const PopupMenuItem(value: 'files', child: Text('Files')), if ((q['status'] as int) == 1 && a.anywhere('quotes', 'choose')) const PopupMenuItem(value: 'choose', child: Text('Choose this one')), if (a.anywhere('quotes', 'remove')) const PopupMenuItem(value: 'remove', child: Text('Remove'))]) : null,
                  onTap: open && (q['status'] as int) == 0 && a.anywhere('quotes', 'receive') ? () => enterPrices(context, q, needs) : () => openQuoteFiles(context, q),
                ),
            ]),
          ],
        );
      },
    );
  }

  Future<void> _quoteMenu(BuildContext context, String v, Map<String, Object?> p, Map<String, Object?> q, List<Map<String, Object?>> needs) async {
    final s = School.of(context);
    if (v == 'prices') return enterPrices(context, q, needs);
    if (v == 'files') return openQuoteFiles(context, q);
    if (v == 'remove') {
      s.sync.act('quotes', 'remove', QuotesRemove(id: q['id'] as List<int>), what: 'Removed a quotation', local: (l) => l.remove('quotes', {'id': q['id']}));
      return;
    }
    final ok = await openForm(context, title: 'Choose ${q['sname']}', intro: 'Say why this quotation is chosen. It is kept with the order.', submit: 'Choose', fields: const [FieldSpec('reason', 'Why', required: true, max: 300, hint: 'Lowest price, best quality, nearest ...')], onSubmit: (x) async {
      s.sync.act('quotes', 'choose', QuotesChoose(id: q['id'] as List<int>, reason: x.text('reason')!), what: 'Chose the quotation of ${q['sname']}', local: (l) => l.put('quotes', {...q, 'status': 2, 'reason': x.text('reason')}));
    });
    if (ok) done('Chosen.', offline: !s.sync.online);
  }
}

Future<void> askSupplier(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final asked = s.db.select('SELECT supplier FROM quotes WHERE purchase = ?', [p['id']]).map((r) => hexOf(r['supplier'])).toSet();
  final list = [for (final r in s.db.select('SELECT id, name FROM suppliers WHERE closed = 0 ORDER BY name')) if (!asked.contains(hexOf(r['id']))) r];
  if (list.isEmpty) return done('Every supplier was asked already. Add a supplier first.');
  final v = await pickWord(context, title: 'Ask which supplier', options: [for (final r in list) (hexOf(r['id']), r['name'] as String)]);
  if (v == null) return;
  final id = newId();
  s.sync.act('quotes', 'ask', QuotesAsk(id: id, purchase: p['id'] as List<int>, supplier: bytesOf(v)), what: 'Asked a supplier for a quotation', local: (l) => l.put('quotes', {'id': id, 'purchase': p['id'], 'supplier': bytesOf(v), 'status': 0, 'staff': s.meBytes, 'created': _now()}));
}

/// The supplier's own papers (a PDF or a photo of the quotation): whoever enters the prices adds them until one quotation is chosen; the others open them.
Future<void> openQuoteFiles(BuildContext context, Map<String, Object?> q) {
  final id = hexOf(q['id']);
  return sheet<void>(
    context,
    title: 'Quotation of ${q['sname']}',
    builder: (_) => SchoolWatch<Map<String, Object?>?>(
      tables: const {'quotes'},
      query: (db, s) => db.first('SELECT status, files, note, reason FROM quotes WHERE id = ?', [bytesOf(id)]),
      builder: (c, now) {
        if (now == null) return const Note('This quotation is not here any more.');
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if ((now['note'] as String?)?.isNotEmpty == true) Line('Note', '${now['note']}'),
          if ((now['reason'] as String?)?.isNotEmpty == true) Line('Why chosen', '${now['reason']}'),
          DeptFiles(kind: 'quotes', of: id, files: deptFilesOf(now['files']), may: (now['status'] as int) < 2 && School.of(c).access.anywhere('quotes', 'receive'), top: 8),
        ]);
      },
    ),
  );
}

Future<void> enterPrices(BuildContext context, Map<String, Object?> q, List<Map<String, Object?>> needs) async {
  final s = School.of(context);
  final have = {for (final l in s.db.select('SELECT need, price FROM quote_lines WHERE quote = ?', [q['id']])) hexOf(l['need']): l['price'] as int};
  final ok = await openForm(
    context,
    title: 'Prices of ${q['sname']}',
    intro: 'The price of one unit of each item, as the supplier gave it. Every item needs a price.',
    submit: 'Save the prices',
    fields: [
      for (final n in needs) FieldSpec('n${hexOf(n['id'])}', '${n['name']} (${qty(n['quantity'])} ${n['unit']})', type: FieldType.money, required: true, value: have[hexOf(n['id'])] == null ? plainMoney(n['price'] as int) : plainMoney(have[hexOf(n['id'])]!)),
      FieldSpec('note', 'Note', max: 300, value: q['note']),
      FieldSpec('valid', 'Prices good until', type: FieldType.date, value: q['valid']),
    ],
    onSubmit: (v) async {
      final lines = [for (final n in needs) QuotesReceive_LinesItem(need: n['id'] as List<int>, price: Int64(needCents(v.text('n${hexOf(n['id'])}'), name: '${n['name']}')))];
      s.sync.act('quotes', 'receive', QuotesReceive(id: q['id'] as List<int>, note: v.text('note'), valid: v.ms('valid') == null ? null : Int64(v.ms('valid')!), lines: lines), what: 'Entered the prices of ${q['sname']}', local: (l) {
        for (final x in lines) {
          l.put('quote_lines', {'quote': q['id'], 'need': x.need, 'price': x.price.toInt()});
        }
        l.put('quotes', {...q, 'status': 1});
      });
    },
  );
  if (ok) done('Prices saved.', offline: !s.sync.online);
}

// ---- orders ----

/// The order for an approved request, from the supplier whose quotation was chosen (or one that is picked).
Future<void> issueOrder(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final chosen = s.db.first('SELECT q.supplier, s.name FROM quotes q JOIN suppliers s ON s.id = q.supplier WHERE q.purchase = ? AND q.status = 2', [p['id']]);
  final suppliers = s.db.select('SELECT id, name FROM suppliers WHERE closed = 0 ORDER BY name');
  if (suppliers.isEmpty) return done('Add a supplier first.');
  // An order takes the prices of the quotation that was chosen: that is the amount to check and to agree to.
  final total = chosen == null
      ? p['total'] as int
      : s.db.select('SELECT n.quantity, coalesce(l.price, n.price) AS price FROM needs n LEFT JOIN quote_lines l ON l.need = n.id AND l.quote = (SELECT id FROM quotes WHERE purchase = ?1 AND status = 2) WHERE n.purchase = ?1', [p['id']]).fold<int>(0, (t, n) => t + ((n['quantity'] as int) * (n['price'] as int) / 1000).round());
  final rules = s.db.first('SELECT small, quotes FROM finrules LIMIT 1');
  final needQuotes = (rules?['quotes'] as int? ?? 0) > 0 && (p['total'] as int) > ((rules?['small'] as int?) ?? 0);
  final ok = await openForm(
    context,
    title: 'Order',
    intro: needQuotes && chosen == null ? 'A purchase of this size needs quotations, and one chosen, before it is ordered.' : 'The order is for the whole request at its prices and releases it for goods to arrive. The app sends nothing to the supplier: print the order or share it.',
    submit: 'Order',
    fields: [
      FieldSpec('supplier', 'Supplier', type: FieldType.select, required: true, value: chosen == null ? hexOf(suppliers.first['id']) : hexOf(chosen['supplier']), options: [for (final r in suppliers) (hexOf(r['id']), r['name'] as String)]),
      const FieldSpec('note', 'Note for the supplier', max: 300),
    ],
    onSubmit: (v) async {
      if (!await budgetOk(context, category: (p['category'] as List<int>?) ?? bytesOf(s.db.first("SELECT id FROM categories WHERE name = 'Other'")?['id'] is List ? hexOf(s.db.first("SELECT id FROM categories WHERE name = 'Other'")!['id']) : '000000000000000000000000'), department: p['department'] as List<int>?, amount: total, day: _midnight(_now()))) throw ApiError(0, 'cancelled', 'Not ordered.');
      final name = s.db.first('SELECT name FROM suppliers WHERE id = ?', [bytesOf(v.text('supplier')!)])?['name'];
      if (!context.mounted || !await sure(context, title: 'Order from $name?', body: 'Order "${p['title']}" from $name for ${s.cash(total)}${total != p['total'] ? ' (the prices of the chosen quotation; ${s.cash(p['total'] as int?)} was asked for)' : ''}. It gets an order number from the school.', yes: 'Order')) throw ApiError(0, 'cancelled', 'Not ordered.');
      s.sync.act('orders', 'issue', OrdersIssue(id: newId(), purchase: p['id'] as List<int>, supplier: bytesOf(v.text('supplier')!), note: v.text('note')), what: 'Ordered ${p['title']} from $name');
    },
  );
  if (ok) done('Ordered. The order number comes from the school.', offline: !s.sync.online);
}

String orderNumber(SchoolCtx s, Object? n) => n == null ? 'waiting' : '${(s.db.value('SELECT prefix FROM counters WHERE kind = 2') as String?) ?? 'PO-'}${'$n'.padLeft(5, '0')}';

class OrdersTab extends StatelessWidget {
  const OrdersTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'orders', 'suppliers', 'purchases', 'counters'},
      query: (db, s) => db.select('SELECT o.*, s.name AS sname, p.title AS ptitle, p.status AS pstatus FROM orders o JOIN suppliers s ON s.id = o.supplier JOIN purchases p ON p.id = o.purchase ORDER BY o.number DESC LIMIT 500'),
      builder: (context, rows) => FinList(
        id: 'fin-orders',
        what: 'orders',
        rows: rows,
        text: (o) => '${o['sname']} ${o['ptitle']} ${orderNumber(s, o['number'])}',
        specs: const [FilterSpec('state', 'State', [('0', 'Issued'), ('1', 'Sent'), ('2', 'Cancelled')])],
        match: (o, f) => f['state'] == null || '${o['status']}' == f['state'],
        empty: const EmptyPage(icon: LucideIcons.shoppingCart, title: 'No orders yet', body: 'An order is made from an approved request. It has a number and a PDF to send to the supplier.'),
        item: (context, o) => Item(icon: Icons.assignment_outlined, tint: o['status'] == 2 ? Tint.muted : Tint.ink, title: '${orderNumber(s, o['number'])} · ${o['sname']}', meta: '${o['ptitle']} · ${dayText(o['day'] as int?)} · ${['Issued', 'Sent', 'Cancelled'][(o['status'] as int).clamp(0, 2)]} · ${purchaseStep(o['pstatus'])}', right: s.cash(o['total'] as int?), chevron: true, onTap: () => go(context, OrderPage(id: hexOf(o['id'])))),
      ),
    );
  }
}

class OrderPage extends StatelessWidget {
  const OrderPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'orders', 'needs', 'deliveries', 'sinvoices', 'suppliers', 'purchases'},
      query: (db, s) {
        final o = db.first('SELECT o.*, s.name AS sname, s.phone AS sphone, p.title AS ptitle, p.status AS pstatus FROM orders o JOIN suppliers s ON s.id = o.supplier JOIN purchases p ON p.id = o.purchase WHERE o.id = ?', [bytesOf(id)]);
        if (o == null) return null;
        return {...o, 'needs': db.select('SELECT * FROM needs WHERE purchase = ? ORDER BY position', [o['purchase']]), 'invoiced': db.value("SELECT sum(i.total) FROM sinvoices i WHERE i.\"order\" = ? AND i.status = 1 AND i.reverses IS NULL AND NOT EXISTS (SELECT 1 FROM sinvoices r WHERE r.reverses = i.id)", [o['id']]) ?? 0};
      },
      builder: (context, o) {
        if (o == null) return const DrillPage(title: 'Order', children: [Note('This order is not here.')]);
        final needs = o['needs'] as List<Map<String, Object?>>, cancelled = o['status'] == 2;
        final number = orderNumber(s, o['number']);
        Future<void> pdf({bool send = false}) async {
          final head = await letterhead(context);
          final bytes = await orderPdf(head: head, number: number, day: o['day'] as int, supplier: '${o['sname']}', supplierContact: o['sphone'] as String?, title: '${o['ptitle']}', lines: [for (final n in needs) ['${n['name']}', '${qty(n['quantity'])} ${n['unit']}', c(n['price'] as int?), c(((n['quantity'] as int) * (n['price'] as int) / 1000).round())]], total: o['total'] as int, cash: c, note: o['note'] as String?, orderedBy: userName(s.db, o['staff']), cancelled: cancelled);
          if (!context.mounted) return;
          await saveFile(context, title: 'Save the order', name: 'order-$number.pdf', bytes: bytes, said: 'Order saved as a PDF.');
          if (send && o['status'] == 0 && a.anywhere('orders', 'send')) s.sync.act('orders', 'send', OrdersSend(id: o['id'] as List<int>), what: 'Marked the order as sent', local: (l) => l.put('orders', {...o, 'status': 1, 'sent': _now()}));
        }

        return DrillPage(
          title: '$number · ${o['sname']}',
          subtitle: '${o['ptitle']} · ${['Issued', 'Sent', 'Cancelled'][(o['status'] as int).clamp(0, 2)]}',
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Save as PDF'), onPressed: () => pdf()),
              if (!cancelled && o['status'] == 0 && a.anywhere('orders', 'send')) OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.send_outlined, size: 18), label: const Text('Save and mark as sent'), onPressed: () => pdf(send: true)),
              OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () => go(context, PurchasePage(id: hexOf(o['purchase']))), child: const Text('Goods received')),
              if (!cancelled && a.anywhere('orders', 'cancel')) OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46), foregroundColor: Ex.redInk), onPressed: () => _cancel(context, o), child: const Text('Cancel the order')),
            ]),
            const SizedBox(height: 14),
            FinTable(heads: const ['Item', 'Quantity', 'Amount'], wide: const [2], rows: [for (final n in needs) ['${n['name']}\nat ${c(n['price'] as int?)}', '${qty(n['quantity'])} ${n['unit']} (got ${qty(n['got'])})', c(((n['quantity'] as int) * (n['price'] as int) / 1000).round())]], sums: ['Total', '', c(o['total'] as int?)]),
            Padding(padding: const EdgeInsets.only(top: 10), child: Text('Invoiced so far: ${c(asInt(o['invoiced']))}', style: Ex.text(size: 13, color: kMuted))),
            if (a.anywhere('sinvoices', 'enter') && !cancelled) Padding(padding: const EdgeInsets.only(top: 10), child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.add, size: 18), label: const Text('Enter the supplier\'s invoice'), onPressed: () => openInvoiceForm(context, order: o))),
          ],
        );
      },
    );
  }

  Future<void> _cancel(BuildContext context, Map<String, Object?> o) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Cancel the order', intro: 'Nothing has arrived and nothing is invoiced. The request goes back to approved.', submit: 'Cancel the order', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      s.sync.act('orders', 'cancel', OrdersCancel(id: o['id'] as List<int>, reason: v.text('reason')!), what: 'Cancelled the order', local: (l) => l.put('orders', {...o, 'status': 2}));
    });
    if (ok) done('Order cancelled.', offline: !s.sync.online);
  }
}

// ---- supplier invoices and their payment ----

const invoiceSteps = ['Waiting for approval', 'Approved', 'Refused'];

Future<void> openInvoiceForm(BuildContext context, {Map<String, Object?>? order}) async {
  final s = School.of(context);
  final orders = s.db.select("SELECT o.id, o.number, o.supplier, o.total, s.name AS sname FROM orders o JOIN suppliers s ON s.id = o.supplier WHERE o.status < 2 ORDER BY o.number DESC");
  final ok = await openForm(
    context,
    title: 'Enter a supplier\'s invoice',
    intro: 'It is checked against the order and what has arrived. If it is not the same it waits for someone else to approve it; once approved it is owed to the supplier.',
    submit: 'Enter',
    fields: [
      supplierField(s.db, 'supplier', value: order == null ? null : hexOf(order['supplier'])),
      FieldSpec('order', 'For the order', type: FieldType.select, value: order == null ? '' : hexOf(order['id']), options: [('', 'No order'), for (final o in orders) (hexOf(o['id']), '${orderNumber(s, o['number'])} · ${o['sname']} · ${s.cash(o['total'] as int?)}')]),
      const FieldSpec('ref', 'Their invoice number', max: 60),
      FieldSpec('day', 'Date of the invoice', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('due', 'Due on', type: FieldType.date),
      const FieldSpec('total', 'Total', type: FieldType.money, required: true),
      const FieldSpec('note', 'Note', max: 300),
    ],
    onSubmit: (v) async {
      final total = needCents(v.text('total')), sup = bytesOf(v.text('supplier')!), ord = v.text('order');
      final name = s.db.first('SELECT name FROM suppliers WHERE id = ?', [sup])?['name'];
      if (!await sure(context, title: 'Enter ${s.cash(total)}?', body: 'Enter the invoice of $name for ${s.cash(total)}.', yes: 'Enter')) throw ApiError(0, 'cancelled', 'Not entered.');
      s.sync.act('sinvoices', 'enter', SinvoicesEnter(id: newId(), supplier: sup, order: ord == null ? null : bytesOf(ord), ref: v.text('ref'), day: Int64(v.ms('day') ?? _midnight(_now())), due: v.ms('due') == null ? null : Int64(v.ms('due')!), total: Int64(total), note: v.text('note')), what: 'Entered the invoice of $name');
    },
  );
  if (ok) done('Entered. The school checks it against the order.', offline: !s.sync.online);
}

class InvoicesTab extends StatelessWidget {
  const InvoicesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'sinvoices', 'suppliers'},
      query: (db, s) => db.select('SELECT i.*, s.name AS sname, (SELECT 1 FROM sinvoices r WHERE r.reverses = i.id) AS reversed FROM sinvoices i JOIN suppliers s ON s.id = i.supplier ORDER BY i.status = 0 DESC, i.day DESC, i.number DESC LIMIT 800'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('A supplier\'s invoice is what the school owes them. It is compared with the order and with what has arrived; if they differ, someone else approves it before it counts. Payment can be in parts.'),
        FinList(
          id: 'fin-sinvoices',
          what: 'invoices',
          rows: rows,
          text: (i) => '${i['sname']} ${i['ref'] ?? ''} ${i['number']}',
          specs: [FilterSpec('state', 'State', [for (var i = 0; i < invoiceSteps.length; i++) ('$i', invoiceSteps[i])]), const FilterSpec('paid', 'Payment', [('owed', 'Still owed'), ('paid', 'Paid')])],
          match: (i, f) => (f['state'] == null || '${i['status']}' == f['state']) && (f['paid'] == null || (i['status'] == 1 && i['reverses'] == null && i['reversed'] != 1 && (f['paid'] == 'paid') == ((i['paid'] as int) >= (i['total'] as int)))),
          empty: const EmptyPage(icon: Icons.receipt_long_outlined, title: 'No supplier invoices', body: 'Enter what suppliers invoice the school, to pay them in parts and keep what is owed.'),
          item: (context, i) => Item(
            icon: Icons.receipt_long_outlined,
            tint: i['status'] == 0 ? Tint.amber : i['status'] == 2 || i['reversed'] == 1 ? Tint.muted : Tint.ink,
            title: '${i['reverses'] != null ? 'Reversal · ' : ''}${i['sname']} · ${s.cash(i['total'] as int?)}',
            meta: '${i['ref'] ?? 'No. ${i['number']}'} · ${dayText(i['day'] as int?)} · ${i['reversed'] == 1 ? 'Reversed' : invoiceSteps[(i['status'] as int).clamp(0, 2)]}${(i['status'] == 1 && i['reverses'] == null && i['reversed'] != 1) ? ' · ${(i['paid'] as int) >= (i['total'] as int) ? 'paid' : '${s.cash(i['paid'] as int?)} paid'}' : ''}${i['match'] == 1 ? ' · differs from the order' : ''}',
            chevron: true,
            onTap: () => openSupplierInvoice(context, hexOf(i['id'])),
          ),
        ),
      ]),
    );
  }
}

void openSupplierInvoice(BuildContext context, String id) => go(context, SupplierInvoicePage(id: id));

class SupplierInvoicePage extends StatelessWidget {
  const SupplierInvoicePage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'sinvoices', 'spays', 'orders', 'deliveries', 'suppliers'},
      query: (db, s) {
        final i = db.first('SELECT i.*, s.name AS sname, (SELECT 1 FROM sinvoices r WHERE r.reverses = i.id) AS reversed FROM sinvoices i JOIN suppliers s ON s.id = i.supplier WHERE i.id = ?', [bytesOf(id)]);
        if (i == null) return null;
        return {...i, 'pays': db.select('SELECT * FROM spays WHERE invoice = ? ORDER BY day, number', [i['id']]), 'order': i['order'] == null ? null : db.first('SELECT number, total FROM orders WHERE id = ?', [i['order']]), 'received': i['purchase'] == null ? null : db.select('SELECT quantity, price FROM deliveries WHERE purchase = ?', [i['purchase']]).fold<int>(0, (t, d) => t + ((d['quantity'] as int) * (d['price'] as int) / 1000).round())};
      },
      builder: (context, i) {
        if (i == null) return const DrillPage(title: 'Invoice', children: [Note('This invoice is not here.')]);
        final status = i['status'] as int, owed = (i['total'] as int) - (i['paid'] as int), reversed = i['reversed'] == 1, isRev = i['reverses'] != null || reversed;
        final mineEntered = i['staff'] != null && hexOf(i['staff']) == a.me, mineApproved = i['approver'] != null && hexOf(i['approver']) == a.me;
        final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) == 1;
        return DrillPage(
          title: '${i['sname']} · ${c(i['total'] as int?)}',
          subtitle: '${i['ref'] ?? 'No. ${i['number']}'} · ${reversed ? 'Reversed' : invoiceSteps[status.clamp(0, 2)]}',
          children: [
            if (reversed) const Padding(padding: EdgeInsets.only(bottom: 10), child: Note('This invoice was reversed: nothing is owed for it.', tint: Tint.muted)),
            if (i['order'] != null)
              FinTable(heads: const ['Check', 'Amount'], rows: [['The order ${orderNumber(s, (i['order'] as Map)['number'])}', c((i['order'] as Map)['total'] as int?)], ['What has arrived', c(i['received'] as int?)], ['This invoice', c(i['total'] as int?)], ['Difference from what arrived', c(i['diff'] as int?)]], strong: const {3}),
            if (i['match'] == 1) const Padding(padding: EdgeInsets.only(top: 10), child: Note('This invoice is not the same as what was ordered and received. Someone else checks it before it counts.', tint: Tint.amber)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (status == 0 && a.anywhere('sinvoices', 'approve') && (!mineEntered || relaxed)) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.check, size: 18), label: const Text('Approve'), onPressed: () async {
                if (!await sure(context, title: 'Approve ${c(i['total'] as int?)}?', body: 'The invoice of ${i['sname']} for ${c(i['total'] as int?)} is accepted${i['match'] == 1 ? ', although it differs from the order by ${c((i['diff'] as int?)?.abs())}' : ''}. It is then owed to them.', yes: 'Approve')) return;
                s.sync.act('sinvoices', 'approve', SinvoicesApprove(id: i['id'] as List<int>), what: 'Approved the invoice of ${i['sname']}', local: (l) => l.put('sinvoices', {...i, 'status': 1, 'approver': s.meBytes}));
              }),
              if (status == 0 && a.anywhere('sinvoices', 'refuse')) OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), onPressed: () => _refuse(context, i), child: const Text('Refuse')),
              if (status == 1 && !isRev && owed > 0 && a.anywhere('spays', 'pay') && ((!mineEntered && !mineApproved) || relaxed)) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.payments_outlined, size: 18), label: const Text('Record a payment'), onPressed: () => payInvoice(context, i)),
              if (status == 1 && !isRev && (i['paid'] as int) == 0 && a.anywhere('sinvoices', 'reverse')) OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46), foregroundColor: Ex.redInk), onPressed: () => _reverse(context, i), child: const Text('Reverse the invoice')),
            ]),
            if (status == 1 && !isRev && owed > 0 && (mineEntered || mineApproved) && !relaxed) const Padding(padding: EdgeInsets.only(top: 10), child: Note('Someone else pays this invoice: the person who entered or approved it does not.', tint: Tint.muted)),
            Group(title: 'Payments', top: 18, empty: isRev ? 'Nothing was paid.' : 'Nothing paid yet. ${c(owed)} is owed.', children: [for (final p in i['pays'] as List<Map<String, Object?>>) Item(icon: Icons.payments_outlined, tint: p['reverses'] != null ? Tint.muted : Tint.teal, title: '${p['reverses'] != null ? 'Reversal ' : ''}${c(p['amount'] as int?)}', meta: '${dayText(p['day'] as int?)} · ${methodNames[(p['method'] as int).clamp(0, 5)]}${p['reference'] != null ? ' · ${p['reference']}' : ''}${p['reason'] != null ? ' · ${p['reason']}' : ''}', trailing: p['reverses'] == null && a.anywhere('spays', 'reverse') ? tipButton('Reverse', Icons.undo, () => _reversePay(context, p)) : null)]),
            Padding(padding: const EdgeInsets.only(top: 10), child: Text('Paid ${c(i['paid'] as int?)} of ${c(i['total'] as int?)}. Owed now: ${c(owed < 0 || isRev ? 0 : owed)}.', style: Ex.text(size: 13, color: kMuted))),
          ],
        );
      },
    );
  }

  Future<void> _refuse(BuildContext context, Map<String, Object?> i) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Refuse the invoice', submit: 'Refuse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async => s.sync.act('sinvoices', 'refuse', SinvoicesRefuse(id: i['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the invoice of ${i['sname']}', local: (l) => l.put('sinvoices', {...i, 'status': 2})));
    if (ok) done('Refused.', offline: !s.sync.online);
  }

  Future<void> _reverse(BuildContext context, Map<String, Object?> i) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Reverse the invoice', intro: 'It is taken off what is owed. The invoice stays, with your reason.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      if (!await sure(context, title: 'Reverse ${s.cash(i['total'] as int?)}?', body: 'Take the invoice of ${i['sname']} off what is owed.', yes: 'Reverse', danger: true)) throw ApiError(0, 'cancelled', 'Not reversed.');
      s.sync.act('sinvoices', 'reverse', SinvoicesReverse(id: i['id'] as List<int>, reversal: newId(), reason: v.text('reason')!), what: 'Reversed the invoice of ${i['sname']}');
    });
    if (ok) done('Reversed.', offline: !s.sync.online);
  }

  Future<void> _reversePay(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Reverse the payment', intro: 'The payment stays in the books, with your reason, and the invoice is owed again.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      if (!await sure(context, title: 'Reverse ${s.cash(p['amount'] as int?)}?', body: 'The payment to the supplier is taken back.', yes: 'Reverse', danger: true)) throw ApiError(0, 'cancelled', 'Not reversed.');
      s.sync.act('spays', 'reverse', SpaysReverse(id: p['id'] as List<int>, reversal: newId(), reason: v.text('reason')!), what: 'Reversed a payment to the supplier');
    });
    if (ok) done('Reversed.', offline: !s.sync.online);
  }
}

/// A payment to a supplier, all or part of what is owed. The app records it; it sends no money.
Future<void> payInvoice(BuildContext context, Map<String, Object?> i) async {
  final s = School.of(context);
  final owed = (i['total'] as int) - (i['paid'] as int);
  final ok = await openForm(
    context,
    title: 'Record a payment',
    intro: 'Record money the school paid ${i['sname']}. ${s.cash(owed)} is owed. The app sends no money; this is for the books.',
    submit: 'Record',
    fields: [
      FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: plainMoney(owed)),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: methodOptions()),
      FieldSpec('account', 'From which account', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', hint: 'Needed for M-Pesa, bank and cheque', max: 80),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), m = int.parse(v.text('method') ?? '2'), ref = v.text('reference');
      if (amount > owed) throw ApiError(0, 'bad_args', 'Only ${s.cash(owed)} is owed on this invoice.');
      if ((m == 1 || m == 2 || m == 3) && ref == null) throw ApiError(0, 'bad_args', 'Give the reference of the payment.');
      if (!await sure(context, title: 'Record ${s.cash(amount)}?', body: '${s.cash(amount)} was paid to ${i['sname']} by ${methodNames[m].toLowerCase()}.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
      final acc = v.text('account');
      s.sync.act('spays', 'pay', SpaysPay(id: newId(), invoice: i['id'] as List<int>, amount: Int64(amount), method: Int64(m), account: acc == null ? null : bytesOf(acc), day: Int64(v.ms('day') ?? _midnight(_now())), reference: ref), what: 'Recorded ${s.cash(amount)} paid to ${i['sname']}');
    },
  );
  if (ok) done('Recorded. The payment gets its number from the school.', offline: !s.sync.online);
}

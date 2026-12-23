// Sending invoices to parents (invoices.send): the engine pushes and posts a news item to the
// student's guardians who pay fees, with what is due, when, the invoice number and the paybill.
// One invoice per action; a class or everyone who owes is a loop. The engine refuses an invoice sent
// in the last 6 hours (send_too_soon) and closed ones (invoice_closed), so those are skipped here.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart' show streamName;

const sendGap = 6 * 3600000;

/// One open invoice with money left on it.
class OwedInvoice {
  const OwedInvoice(this.id, this.student, this.name, this.stream, this.balance, this.sent);
  final String id;
  final String student;
  final String name;
  final String? stream;
  final int balance;
  final int? sent;
  bool get fresh => sent != null && DateTime.now().millisecondsSinceEpoch - sent! < sendGap;
}

/// A student who owes, with their open invoices.
class Owing {
  Owing(this.student, this.name, this.stream, this.invoices, this.inApp);
  final String student;
  final String name;
  final String? stream;
  final List<OwedInvoice> invoices;

  /// Guardians who use the app (the send reaches only them).
  final int inApp;
  int get balance => invoices.fold(0, (a, i) => a + i.balance);
  int? get sent => invoices.map((i) => i.sent).whereType<int>().fold<int?>(null, (a, b) => a == null || b > a ? b : a);
  List<OwedInvoice> get sendable => [
    for (final i in invoices)
      if (!i.fresh) i,
  ];
}

const owedSql = '''SELECT i.id, i.student, i.sent, st.name, p.stream,
    i.total - coalesce(i.waived, 0) - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS bal,
    (SELECT count(*) FROM guardians g JOIN memberships m ON m.user = g.user AND m.status = 1 WHERE g.student = i.student) AS inapp
  FROM invoices i JOIN students st ON st.id = i.student LEFT JOIN placements p ON p.student = i.student AND p."left" IS NULL
  WHERE i.status IN (0, 1) AND st.status = 0''';

/// Students who owe, most owed first.
List<Owing> owing(Db db, {String? student}) {
  final by = <String, Owing>{};
  for (final r in db.select(student == null ? owedSql : '$owedSql AND i.student = ?', [if (student != null) bytesOf(student)])) {
    final bal = (r['bal'] as int?) ?? 0;
    if (bal <= 0) continue;
    final sid = hexOf(r['student']);
    final stream = r['stream'] == null ? null : hexOf(r['stream']);
    final o = by.putIfAbsent(sid, () => Owing(sid, (r['name'] as String?) ?? 'A student', stream, [], (r['inapp'] as int?) ?? 0));
    o.invoices.add(OwedInvoice(hexOf(r['id']), sid, o.name, stream, bal, r['sent'] as int?));
  }
  return by.values.toList()..sort((a, b) => b.balance.compareTo(a.balance));
}

/// "Sent 2 days ago" / "Not sent yet".
String sentWords(int? sent) => sent == null ? 'Not sent yet' : 'Sent ${ago(sent)}';

/// Sends every invoice of [who] that was not sent in the last 6 hours. Returns how many went.
int sendInvoices(SchoolCtx s, List<Owing> who) {
  var n = 0;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final o in who) {
    for (final i in o.sendable) {
      s.sync.act(
        'invoices',
        'send',
        InvoicesSend(id: bytesOf(i.id)),
        what: 'Send ${o.name}\'s invoice',
        local: (l) => l.put('invoices', {'id': bytesOf(i.id), 'sent': now}),
      );
      n++;
    }
  }
  return n;
}

/// One student's invoices, after a confirm.
Future<void> sendOne(BuildContext context, Owing o) async {
  final s = School.of(context);
  if (o.sendable.isEmpty) return toast('${o.name}\'s invoice went ${ago(o.sent)}. You can send it again 6 hours after that.');
  final ok = await confirm(
    context,
    title: 'Send ${o.name}\'s invoice?',
    body: o.inApp == 0
        ? 'No guardian of ${o.name} uses the app yet, so nobody gets it until one joins.'
        : 'Their guardians who pay fees get a notification with ${s.cash(o.balance)} due, the invoice number and how to pay.',
    yes: 'Send',
  );
  if (!ok) return;
  sendInvoices(s, [o]);
  done('Invoice sent to ${o.name}\'s guardians.', offline: !s.sync.online);
}

/// The send button on the Owing tab: everyone who owes, or one class.
Future<void> sendMany(BuildContext context, List<Owing> all) async {
  final s = School.of(context);
  final ready = [
    for (final o in all)
      if (o.sendable.isNotEmpty) o,
  ];
  if (ready.isEmpty) return toast('Every invoice went out in the last 6 hours.');
  final classes = <String, List<Owing>>{};
  for (final o in ready) {
    if (o.stream != null) classes.putIfAbsent(o.stream!, () => []).add(o);
  }
  final names = {for (final k in classes.keys) k: streamName(s.db, k)};
  final keys = classes.keys.toList()..sort((a, b) => names[a]!.compareTo(names[b]!));
  final pick = await pickOne<String>(
    context,
    title: 'Send invoices',
    options: [
      ('*', 'Everyone who owes', '${plural(ready.length, 'student')} · ${s.cash(ready.fold<int>(0, (a, o) => a + o.balance))}'),
      for (final k in keys) (k, names[k]!, '${plural(classes[k]!.length, 'student')} · ${s.cash(classes[k]!.fold<int>(0, (a, o) => a + o.balance))}'),
    ],
  );
  if (pick == null || !context.mounted) return;
  final who = pick == '*' ? ready : classes[pick]!;
  final skipped = all.length - ready.length;
  final ok = await confirm(
    context,
    title: 'Send ${plural(who.length, 'invoice')}?',
    body:
        'Guardians who pay fees get a notification with what is due and how to pay.${pick == '*' && skipped > 0 ? ' ${plural(skipped, 'student')} sent in the last 6 hours are left out.' : ''}',
    yes: 'Send',
  );
  if (!ok) return;
  final n = sendInvoices(s, who);
  done('${plural(n, 'invoice')} sent.', offline: !s.sync.online);
}

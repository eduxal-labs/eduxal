// M-Pesa: prompts (requests.push / requests.cancel, resource 50) and the school's channels.
//
// A prompt is a synced action that adds a requests row (status 0); the school asks Safaricom to
// prompt the phone and the row moves on by itself: 1 paid (payment set), 2 cancelled, 3 failed
// (result says why), 4 no answer after about three minutes. Amounts are cents and M-Pesa takes whole
// units, so every amount sent is a multiple of 100. Prompts need a connection: a prompt that
// arrives on someone's phone hours later would only confuse.
//
// Channels (the school's paybill or till) are managed over HTTP by holders of channels.manage;
// credentials are checked with Safaricom, stored by System and never come back. Devices only see the
// synced channels rows, which show how to pay from any phone.

import 'dart:async';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

/// Rounds cents up to a whole unit (M-Pesa takes no cents).
int wholeUp(int cents) => cents <= 0 ? 0 : ((cents + 99) ~/ 100) * 100;

/// Why the school refused a prompt, in plain words.
const requestReasons = {
  'no_channel': 'The school has not set up M-Pesa prompts yet. Pay with the paybill instead; it shows here once the school receives it.',
  'amount_whole': 'M-Pesa takes whole amounts only. Choose an amount without cents.',
  'prompt_open': 'A prompt went to this phone less than a minute ago. Answer that one, or wait a minute and try again.',
  'invoice_closed': 'This invoice is already paid or cancelled, so nothing more is due on it.',
};

/// A failed prompt's result (Safaricom's code and text) in plain words.
String requestResult(String? result) {
  final r = (result ?? '').trim();
  final code = RegExp(r'^(\d+)').firstMatch(r)?.group(1);
  switch (code) {
    case '1':
      return 'There was not enough money in M-Pesa for this amount.';
    case '1032':
      return 'The prompt was cancelled on the phone.';
    case '1037':
      return 'The phone could not be reached. Check it is on and has signal, then try again.';
    case '2001':
      return 'The M-Pesa PIN was wrong.';
    case '1001':
      return 'Another M-Pesa payment was going on on that phone. Try again in a minute.';
    case '1019':
      return 'The prompt expired before it was answered.';
    case '1025' || '9999':
      return 'M-Pesa could not send the prompt. Try again.';
  }
  final text = r.replaceFirst(RegExp(r'^\d+\s*'), '');
  if (text.isEmpty) return 'M-Pesa could not complete the payment.';
  if (RegExp(r'invalid\s*phone', caseSensitive: false).hasMatch(text)) return 'M-Pesa did not accept this phone number. Check it is a Safaricom number.';
  if (RegExp(r'invalid\s*amount', caseSensitive: false).hasMatch(text)) return 'M-Pesa did not accept this amount.';
  return '${text[0].toUpperCase()}${text.substring(1)}${text.endsWith('.') ? '' : '.'}';
}

/// The status of a requests row in plain words.
String requestState(Map<String, Object?> r) => switch (r['status']) {
  0 => 'Waiting for the PIN',
  1 => 'Paid',
  2 => 'Cancelled',
  3 => requestResult(r['result'] as String?),
  _ => 'No answer',
};

/// Whether a prompt can be sent now: online (or the demo, which pretends).
bool canPrompt(SchoolCtx s) => demoMode || s.sync.online;

/// requests.push: asks M-Pesa to prompt [phone] for [amount] cents (rounded up to a whole unit).
/// Returns the request's id.
Uint8List pushRequest(SchoolCtx s, {required Object student, Object? invoice, required String phone, required int amount, required String what}) {
  final id = newId();
  final at = DateTime.now().millisecondsSinceEpoch;
  final cents = wholeUp(amount);
  final st = student is String ? bytesOf(student) : student as List<int>;
  final inv = invoice == null ? null : (invoice is String ? bytesOf(invoice) : invoice as List<int>);
  s.sync.act(
    'requests',
    'push',
    RequestsPush(id: id, student: st, invoice: inv, phone: phone, amount: Int64(cents)),
    what: what,
    local: (l) => l.put('requests', {
      'id': id,
      'checkout': 'local-${hexOf(id)}',
      'student': st,
      'invoice': inv,
      'phone': phone,
      'amount': cents,
      'status': 0,
      'user': s.meBytes,
      'created': at,
      'updated': at,
    }),
  );
  if (demoMode) _demoAnswer(s, id);
  return id;
}

void cancelRequest(SchoolCtx s, List<int> id) => s.sync.act(
  'requests',
  'cancel',
  RequestsCancel(id: id),
  what: 'Cancel an M-Pesa prompt',
  local: (l) => l.put('requests', {'id': id, 'status': 2, 'updated': DateTime.now().millisecondsSinceEpoch}),
);

/// The demo has no school to answer: a few seconds later the prompt is paid, as M-Pesa would.
void _demoAnswer(SchoolCtx s, Uint8List id) {
  Timer(const Duration(seconds: 4), () {
    final db = s.db;
    final r = db.first('SELECT * FROM requests WHERE id = ?', [id]);
    if (r == null || r['status'] != 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final pay = newId();
    final amount = r['amount'] as int;
    db.tx(() {
      db.execute('INSERT INTO payments (id, student, amount, method, reference, payer, paid, status, created) VALUES (?, ?, ?, 1, ?, ?, ?, 0, ?)', [
        pay,
        r['student'],
        amount,
        'SLK${now % 10000000}',
        r['phone'],
        now,
        now,
      ]);
      final inv = r['invoice'];
      if (inv != null) {
        db.execute('INSERT INTO settlements (payment, invoice, amount, created) VALUES (?, ?, ?, ?)', [pay, inv, amount, now]);
        db.execute('UPDATE invoices SET settled = settled + ?, updated = ? WHERE id = ?', [amount, now, inv]);
        db.execute('UPDATE invoices SET status = CASE WHEN settled >= total - waived THEN 2 ELSE 1 END WHERE id = ?', [inv]);
      }
      db.execute("UPDATE requests SET status = 1, payment = ?, checkout = ?, updated = ? WHERE id = ?", [pay, 'ws_CO_demo_${now % 100000}', now, id]);
      // the demo's outbox never sends: mark the prompt as applied so it does not wait to sync
      for (final c in db.select("SELECT id, \"values\" FROM changes WHERE status IN (0, 1) AND \"values\" LIKE '%\"name\":\"push\"%'")) {
        db.execute('UPDATE changes SET status = 2 WHERE id = ?', [c['id']]);
      }
      db.touch({'requests', 'payments', 'settlements', 'invoices', 'changes'});
    });
  });
}

/// The change that sent an action, newest first (to follow its answer).
String? lastChange(Db db) {
  final v = db.value('SELECT id FROM changes ORDER BY created DESC LIMIT 1');
  return v == null ? null : hexOf(v);
}

/// Failed prompts (no answer or failed) of the last week that were not sent again since.
const failedRequestsSql = '''SELECT r.*, st.name AS sname FROM requests r LEFT JOIN students st ON st.id = r.student
  WHERE r.status IN (3, 4) AND r.updated > ?
  AND NOT EXISTS (SELECT 1 FROM requests n WHERE n.student = r.student AND coalesce(n.invoice, x'00') = coalesce(r.invoice, x'00') AND n.created > r.created)
  ORDER BY r.updated DESC''';

/// Office: sends the prompts that did not go through again, to the same phones and amounts.
/// Asks, then sends the prompts again and says so. True when they were sent.
Future<bool> resendRequests(BuildContext context, List<Map<String, Object?>> rows) async {
  final s = School.of(context);
  if (rows.isEmpty) return false;
  if (!s.access.anywhere('requests', 'push')) {
    toast('You cannot send M-Pesa prompts. Share the paybill and invoice number instead.', bad: true);
    return false;
  }
  if (!canPrompt(s)) {
    toast('M-Pesa prompts need a connection. Try again when online.', bad: true);
    return false;
  }
  final one = rows.length == 1;
  final r0 = rows.first;
  final ok = await confirm(
    context,
    title: one ? 'Send the prompt again?' : 'Send ${rows.length} prompts again?',
    body: one
        ? '${r0['phone']} gets an M-Pesa prompt for ${s.cash(wholeUp((r0['amount'] as int?) ?? 0))} for ${r0['sname'] ?? 'the student'}\'s fees.'
        : 'Each phone gets an M-Pesa prompt for the same amount as before, ${s.cash(rows.fold<int>(0, (t, r) => t + wholeUp((r['amount'] as int?) ?? 0)))} in all. People only pay if they enter their PIN.',
    yes: 'Send',
  );
  if (!ok) return false;
  for (final r in rows) {
    pushRequest(
      s,
      student: r['student']!,
      invoice: r['invoice'],
      phone: r['phone'] as String,
      amount: (r['amount'] as int?) ?? 0,
      what: 'Send an M-Pesa prompt again to ${r['phone']} for ${r['sname'] ?? 'a student'}',
    );
  }
  done(one ? 'Prompt sent. It shows here if it does not go through.' : '${plural(rows.length, 'prompt')} sent.');
  return true;
}

// ---------- channels (Payment details) ----------

const _kinds = {0: 'Paybill', 1: 'Till'};
const channelStatus = {2: 'Active', 3: 'Turned off'};

/// Why System refused a channel change, in plain words.
String channelError(Object e) {
  if (e is ApiError) {
    return switch (e.code) {
      'credentials_rejected' => 'Safaricom did not accept these details. Check the consumer key, consumer secret and passkey from the Daraja portal.',
      'channel_exists' => 'This paybill or till is already added.',
      'payments_not_set_up' => 'M-Pesa is not set up on Eduxal yet. Try again later.',
      'forbidden' => 'You cannot change the school\'s payment details.',
      _ => errorText(e),
    };
  }
  return errorText(e);
}

void openChannels(BuildContext context) => go(context, const ChannelsPage());

/// Development: the add form by itself (START=sunrise/fees/channel).
void openChannelForm(BuildContext context) {
  final s = School.of(context);
  openSheet<List<Json>>(
    context,
    title: 'Add a paybill or till',
    builder: (c) => _ChannelForm(school: s),
  );
}

/// Payment details: the school's M-Pesa paybills and tills. Online only (credentials go to System).
class ChannelsPage extends StatefulWidget {
  const ChannelsPage({super.key});
  @override
  State<ChannelsPage> createState() => _ChannelsPageState();
}

class _ChannelsPageState extends State<ChannelsPage> {
  List<Json>? _items;
  Object? _error;
  bool _loading = false;

  SchoolCtx get s => School.of(context);
  bool get _live => !demoMode && s.sync.online;

  /// Whether the list came from the server (else from this device's copy, while offline).
  bool _fresh = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // first open, and again once the connection is back (School rebuilds this page when it flips)
    if (!_loading && (_items == null || (_live && !_fresh))) _load();
  }

  /// The synced rows (only active channels are copied): what the demo and offline devices show.
  List<Json> _synced() => [
    for (final r in s.db.select('SELECT id, provider, kind, number, name, account, "primary", status FROM channels ORDER BY "primary" DESC, number'))
      {...r, 'id': hexOf(r['id']), 'primary': r['primary'] == 1},
  ];

  Future<void> _load() async {
    if (!_live) {
      setState(() => _items = _synced());
      return;
    }
    setState(() => _loading = true);
    try {
      final items = await api.channels(s.id);
      if (mounted) setState(() => (_items = channelItems(items), _error = null, _fresh = true));
    } catch (e) {
      if (mounted) setState(() => (_items = _synced(), _error = e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _offline() {
    if (demoMode) {
      toast('Saving payment details works when connected. This demo has no server.');
      return true;
    }
    if (!s.sync.online) {
      toast('Changing payment details needs a connection.', bad: true);
      return true;
    }
    return false;
  }

  Future<void> _edit([Json? ch]) async {
    // the demo opens the form (to see it) and stops at Save
    if (!demoMode && _offline()) return;
    final items = await openSheet<List<Json>>(
      context,
      title: ch == null ? 'Add a paybill or till' : 'Edit ${_kinds[ch['kind']] ?? 'channel'} ${ch['number']}',
      builder: (c) => _ChannelForm(school: s, channel: ch),
    );
    if (items != null && mounted) setState(() => _items = channelItems(items));
  }

  Future<void> _remove(Json ch) async {
    if (_offline()) return;
    final ok = await confirm(
      context,
      title: 'Remove ${_kinds[ch['kind']] ?? 'channel'} ${ch['number']}?',
      body: 'Guardians can no longer pay into it from the app or the M-Pesa menu. Payments already received stay.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok) return;
    try {
      final r = await api.removeChannel(s.id, ch['id'] as String);
      if (mounted) setState(() => _items = channelItems(listOf(r['items'])));
      done('Removed.');
    } catch (e) {
      toast(channelError(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items ?? const [];
    final note = demoMode
        ? const Note('This is the demo: the list is the sample school\'s paybill. Adding or changing details works when connected to a school.', tint: Tint.muted)
        : !s.sync.online
        ? const Note('You are offline. This is the paybill this device knows about; adding or changing details needs a connection.', tint: Tint.amber)
        : _error != null
        ? Note('Could not load the payment details: ${channelError(_error!)}', tint: Tint.amber)
        : null;
    return DrillPage(
      title: 'Payment details',
      subtitle: 'M-Pesa paybills and tills',
      action: 'Add',
      onAction: () => _edit(),
      actions: [if (_live) IconButton(tooltip: 'Refresh', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh))],
      rail: [
        const Note(
          'The keys come from the school\'s app on the Safaricom Daraja portal. They are checked with Safaricom when you save and are never shown again, on any device.',
          tint: Tint.muted,
          icon: Icons.lock_outline,
        ),
      ],
      children: [
        if (note != null) ...[const SizedBox(height: 14), note],
        if (_loading && _items == null)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          ),
        Group(
          title: 'Where guardians pay',
          empty: 'No paybill or till yet. Add one so guardians get M-Pesa prompts in the app.',
          children: [
            for (final ch in items)
              Item(
                icon: ch['kind'] == 1 ? Icons.storefront_outlined : Icons.account_balance_outlined,
                tint: ch['status'] == 3 ? Tint.muted : Tint.teal,
                title: '${_kinds[ch['kind']] ?? 'Channel'} ${ch['number']}',
                tag: ch['primary'] == true ? 'Main' : null,
                tagTint: Tint.teal,
                meta: [
                  '${ch['name']}',
                  if ((ch['account'] as String?)?.isNotEmpty == true) 'Account: ${ch['account']}',
                  channelStatus[ch['status']] ?? 'Not active yet',
                ].join(' · '),
                onTap: () => _edit(ch),
                action: 'Remove',
                onAction: () => _remove(ch),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChannelForm extends StatefulWidget {
  const _ChannelForm({required this.school, this.channel});
  final SchoolCtx school;
  final Json? channel;
  @override
  State<_ChannelForm> createState() => _ChannelFormState();
}

class _ChannelFormState extends State<_ChannelForm> {
  late final Json? ch = widget.channel;
  late int _kind = (ch?['kind'] as int?) ?? 0;
  late final _number = TextEditingController(text: ch?['number'] as String? ?? '');
  late final _name = TextEditingController(text: ch?['name'] as String? ?? widget.school.name);
  late final _account = TextEditingController(text: ch?['account'] as String? ?? '');
  final _key = TextEditingController();
  final _secret = TextEditingController();
  final _passkey = TextEditingController();
  final _store = TextEditingController();
  late bool _primary = ch == null ? true : ch?['primary'] == true;
  late bool _active = ch == null || ch?['status'] != 3;
  bool _sandbox = false;
  late bool _newKeys = ch == null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_number, _name, _account, _key, _secret, _passkey, _store]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = widget.school;
    if (demoMode) return toast('Saving payment details works when connected. This demo has no server.');
    final number = _number.text.replaceAll(RegExp(r'\s'), '');
    if (ch == null && !RegExp(r'^\d{5,7}$').hasMatch(number)) return setState(() => _error = 'Type the ${_kind == 0 ? 'paybill (business)' : 'till'} number: 5 to 7 digits.');
    final store = _store.text.replaceAll(RegExp(r'\s'), '');
    if (ch == null && _kind == 1 && store.isNotEmpty && !RegExp(r'^\d{5,8}$').hasMatch(store)) return setState(() => _error = 'The store number has 5 to 8 digits.');
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Give the name guardians see on M-Pesa.');
    if (_newKeys && [_key, _secret, _passkey].any((c) => c.text.trim().isEmpty)) return setState(() => _error = 'Fill in the consumer key, consumer secret and passkey.');
    setState(() => (_busy = true, _error = null));
    try {
      final account = _account.text.trim();
      final keys = _newKeys ? {'key': _key.text.trim(), 'secret': _secret.text.trim(), 'passkey': _passkey.text.trim()} : const <String, Object?>{};
      final Json r;
      if (ch == null) {
        r = await api.addChannel(s.id, {
          'kind': _kind,
          'number': number,
          'name': _name.text.trim(),
          if (_kind == 0 && account.isNotEmpty) 'account': account,
          if (_kind == 1 && store.isNotEmpty) 'store': store,
          'primary': _primary,
          ...keys,
          if (_sandbox) 'sandbox': true,
        });
      } else {
        r = await api.updateChannel(s.id, ch!['id'] as String, {
          if (_name.text.trim() != ch!['name']) 'name': _name.text.trim(),
          if (account != (ch!['account'] ?? '')) 'account': account.isEmpty ? null : account,
          if (_primary != (ch!['primary'] == true)) 'primary': _primary,
          if (_active != (ch!['status'] != 3)) 'status': _active ? 2 : 3,
          ...keys,
        });
      }
      if (!mounted) return;
      if (ch == null && r['callbacks'] == false) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('One more step at Safaricom'),
            content: SelectableText(
              'Safaricom did not accept our payment links for this paybill, so payments from the M-Pesa menu do not show yet. Ask Safaricom to register these links for it:\n\nConfirmation: ${r['confirm'] ?? '-'}\nValidation: ${r['validate'] ?? '-'}\n\nPrompts from the app already work.',
            ),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
          ),
        );
      }
      if (!mounted) return;
      done(ch == null ? 'Saved. Safaricom accepted the details.' : 'Saved.');
      Navigator.of(context).pop(listOf(r['items']));
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = channelError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dec(String label, [String? help]) => InputDecoration(labelText: label, helperText: help);
    Widget secret(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(controller: c, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: dec(label)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ch == null) ...[
          Segments<int>(items: const [(0, 'Paybill'), (1, 'Till (Buy Goods)')], value: _kind, onChanged: (v) => setState(() => _kind = v)),
          const SizedBox(height: 12),
          TextField(controller: _number, keyboardType: TextInputType.number, decoration: dec(_kind == 0 ? 'Paybill (business) number' : 'Till number')),
          if (_kind == 1) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _store,
              keyboardType: TextInputType.number,
              decoration: dec('Store number', 'Issued with the till (head office number); prompts are sent in its name'),
            ),
          ],
          const SizedBox(height: 12),
        ],
        TextField(controller: _name, decoration: dec('Name on M-Pesa', 'What guardians see when they pay')),
        if (_kind == 0) ...[const SizedBox(height: 12), TextField(controller: _account, decoration: dec('Account hint (optional)', 'For example: invoice or admission number'))],
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _primary,
          onChanged: (v) => setState(() => _primary = v),
          title: const Text('Main way to pay'),
          subtitle: const Text('Prompts and the pay sheet use it'),
        ),
        if (ch != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _active,
            onChanged: (v) => setState(() => _active = v),
            title: const Text('Turned on'),
            subtitle: const Text('Turn off to stop payments into it for now'),
          ),
        if (ch != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _newKeys,
            onChanged: (v) => setState(() => _newKeys = v),
            title: const Text('Replace the keys'),
            subtitle: const Text('The saved keys are never shown'),
          ),
        if (_newKeys) ...[
          Text('From the school\'s app on the Safaricom Daraja portal', style: Ex.mutedSmall),
          secret(_key, 'Consumer key'),
          secret(_secret, 'Consumer secret'),
          secret(_passkey, 'Lipa na M-Pesa Online passkey'),
          if (ch == null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _sandbox,
              onChanged: (v) => setState(() => _sandbox = v),
              title: const Text('Test keys (sandbox)'),
              subtitle: const Text('Only for trying it out; no real money moves'),
            ),
        ],
        if (_error != null) ...[const SizedBox(height: 12), Note(_error!, tint: Tint.red, icon: Icons.error_outline)],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Checking…' : 'Save'),
        ),
      ],
    );
  }
}

/// Channels as the API answers them (`primary` is 0/1 there) in the shape the screen uses.
List<Json> channelItems(List<Json> items) => [
  for (final i in items) {...i, 'primary': i['primary'] == true || i['primary'] == 1},
];

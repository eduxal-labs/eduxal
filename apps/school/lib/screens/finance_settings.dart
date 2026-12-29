// Finance settings: the small-school switch (one person may do every step), the currency and the time zone.
// Same pattern as records_settings.dart: the change shows at once and is put back if the school refuses it.
// Each action changes only its own column, so one setting never clears another.

import 'package:eduxal_core/eduxal_core.dart' show toast, openForm, FieldSpec, FieldType, ValuesRead;
import 'package:eduxal_school/ui/icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/days.dart' show readDays;
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import 'office_b_common.dart' show inform, upd, when;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'loan_data.dart';
import 'loans.dart' show exceptLoanLimit, removeLoanException, setLoanMonths;
import 'records_kit.dart';
import 'salaries_advances.dart' show editRules;
import 'salary_data.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'package:eduxal_core/eduxal_core.dart' show ApiError;
import 'package:fixnum/fixnum.dart';

/// The three finance settings as the school holds them.
typedef FinanceSettings = ({bool relaxed, String? currency, String? zone});

FinanceSettings financeSettings(Db db) {
  Map<String, Object?>? r;
  try {
    r = db.first('SELECT relaxed, currency, zone FROM settings LIMIT 1');
  } catch (_) {}
  final c = r?['currency'] as String?, z = r?['zone'] as String?;
  return (relaxed: (r?['relaxed'] ?? 0) == 1, currency: (c == null || c.isEmpty) ? null : c, zone: (z == null || z.isEmpty) ? null : z);
}

/// Common African zones for the short list.
const africanZones = [
  ('Africa/Nairobi', 'East Africa (Nairobi, Kampala, Dar es Salaam, Addis Ababa)'),
  ('Africa/Kigali', 'Central Africa (Kigali, Lusaka, Harare, Maputo)'),
  ('Africa/Johannesburg', 'South Africa'),
  ('Africa/Lagos', 'West Africa (Lagos, Kinshasa, Luanda)'),
  ('Africa/Accra', 'Ghana, Senegal (Accra, Dakar)'),
  ('Africa/Cairo', 'Cairo'),
  ('Africa/Casablanca', 'Morocco'),
];

bool canSetFinanceSettings(SchoolCtx s) => s.access.owner || s.access.anywhere('settings', 'currency') || s.access.anywhere('settings', 'zone');

/// Who sees the Settings tab of Finance: those who set the money basics, and those who look after advances, loans or M-Pesa payouts.
bool seesFinanceSettings(SchoolCtx s) => canSetFinanceSettings(s) || s.access.anywhere('payset', 'view') || s.access.anywhere('payrules', 'set');

Map<String, Object?> _row(SchoolCtx s, Map<String, Object?> more) => {'id': bytesOf(s.id), 'days': readDays(s.db), ...more, 'updated': DateTime.now().millisecondsSinceEpoch};

Future<void> switchRelax(BuildContext context, bool on) async {
  final s = School.of(context);
  if (on && !await confirm(context, title: 'Let one person do every step?', body: 'Anyone who may ask, approve, pay or receive can then do all of these steps alone. Use it only if your office is one person. Every change is kept in the history.', yes: 'Switch on')) return;
  if (!context.mounted) return;
  s.sync.act('settings', 'relax', SettingsRelax(relaxed: on), what: on ? 'One person may do every step' : 'Two people are needed again', local: (l) => l.put('settings', _row(s, {'relaxed': on ? 1 : 0})));
  done(on ? 'One person may now do every step.' : 'Two people are needed again.', offline: !s.sync.online);
}

Future<void> editCurrency(BuildContext context, String? now) async {
  final s = School.of(context);
  final r = await askSheet(context, title: 'Currency', note: 'A three-letter code such as KES, UGX, TZS or USD.', fields: [Ask('code', 'Currency code', initial: now ?? '')], action: 'Save');
  if (r == null) return;
  final c = r['code']!.trim().toUpperCase();
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(c)) return toast('Use a three-letter code such as KES.');
  if (c == now) return;
  s.sync.act('settings', 'currency', SettingsCurrency(currency: c), what: 'Currency: $c', local: (l) => l.put('settings', _row(s, {'currency': c})));
  done('Currency saved.', offline: !s.sync.online);
}

Future<void> editZone(BuildContext context, String? now) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Time zone',
    note: 'Pick one, or type a name such as Africa/Lusaka. Leave it empty to follow the school\'s country.',
    fields: [
      Ask('pick', 'Common zones', optional: true, options: [('', "From the school's country"), ...africanZones], initial: africanZones.any((z) => z.$1 == now) ? now! : ''),
      Ask('name', 'Or type a name', optional: true, hint: 'Africa/Nairobi', initial: africanZones.any((z) => z.$1 == now) ? '' : (now ?? '')),
    ],
    action: 'Save',
  );
  if (r == null) return;
  final typed = r['name']!.trim();
  final z = typed.isNotEmpty ? typed : r['pick']!.trim();
  if (z == (now ?? '')) return;
  s.sync.act('settings', 'zone', SettingsZone(zone: z.isEmpty ? null : z), what: z.isEmpty ? 'Time zone: from the school\'s country' : 'Time zone: $z', local: (l) => l.put('settings', _row(s, {'zone': z.isEmpty ? null : z})));
  done('Time zone saved.', offline: !s.sync.online);
}

// ---------- M-Pesa payouts ----------

Future<void> switchPayouts(BuildContext context, bool on, PayoutSettings now) async {
  final s = School.of(context);
  if (on && now.channel == null) {
    await inform(context, title: 'Choose the payout account first', body: 'M-Pesa payouts need the school\'s payout account. Add it under Payment details (Staff payouts), then choose it here.');
    return;
  }
  final ok = on
      ? await confirm(context, title: 'Switch M-Pesa payouts on?', body: 'Salaries, advances and loans can then be sent to staff by M-Pesa. Every payment is prepared by one person, approved by another and sent by a third with a code. Real money moves unless this is a test school.', yes: 'Switch on')
      : await confirm(context, title: 'Switch M-Pesa payouts off?', body: 'Nothing more can be sent by M-Pesa. Payments already sent are not affected.', yes: 'Switch off');
  if (!ok || !context.mounted) return;
  s.sync.act('payset', 'enable', PaysetEnable(enabled: on), what: on ? 'Switched M-Pesa payouts on' : 'Switched M-Pesa payouts off', local: (l) => upd(l, s.db, 'payset', {'id': bytesOf(s.id), 'enabled': on ? 1 : 0, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done(on ? 'M-Pesa payouts are on.' : 'M-Pesa payouts are off.', offline: !s.sync.online);
}

Future<void> switchPause(BuildContext context, bool pause) async {
  final s = School.of(context);
  if (!await confirm(context, title: pause ? 'Pause all sending?' : 'Resume sending?', body: pause ? 'Nothing is sent by M-Pesa until an owner resumes it. Payments already on their way continue.' : 'Approved payments can be sent again.', yes: pause ? 'Pause' : 'Resume', danger: pause)) return;
  s.sync.act('payset', 'pause', PaysetPause(paused: pause), what: pause ? 'Paused sending' : 'Resumed sending', local: (l) => upd(l, s.db, 'payset', {'id': bytesOf(s.id), 'paused': pause ? 1 : 0, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done(pause ? 'Sending is paused.' : 'Sending is on again.', offline: !s.sync.online);
}

Future<void> editPayoutLimits(BuildContext context, PayoutSettings now) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Payout limits', intro: 'The most one payment may be, and the most that may be sent in one day, in whole shillings. Leave 0 for no limit.', submit: 'Save', fields: [
    FieldSpec('per', 'Most for one payment', type: FieldType.number, required: true, value: '${now.per ~/ 100}'),
    FieldSpec('day', 'Most for one day', type: FieldType.number, required: true, value: '${now.day ~/ 100}'),
  ], onSubmit: (v) async {
    final per = int.tryParse(v.text('per') ?? ''), day = int.tryParse(v.text('day') ?? '');
    if (per == null || day == null || per < 0 || day < 0) throw ApiError(0, 'limit_invalid', 'Type whole shillings, or 0 for no limit.');
    if (per > 0 && day > 0 && per > day) throw ApiError(0, 'limit_order', 'One payment cannot be allowed more than a whole day.');
    s.sync.act('payset', 'limits', PaysetLimits(per: Int64(per * 100), day: Int64(day * 100)), what: 'Set the payout limits', local: (l) => upd(l, s.db, 'payset', {'id': bytesOf(s.id), 'per': per * 100, 'day': day * 100, 'updated': DateTime.now().millisecondsSinceEpoch}));
  });
  if (ok) done('Limits saved.', offline: !s.sync.online);
}

Future<void> chooseChannel(BuildContext context, PayoutSettings now) async {
  final s = School.of(context);
  final rows = s.db.select('SELECT id, number, name, status FROM channels WHERE provider = 3 ORDER BY number');
  if (rows.isEmpty) {
    await inform(context, title: 'No payout account yet', body: 'Add the school\'s payout account under Payment details, in the Staff payouts group. Then choose it here.');
    return;
  }
  if (!context.mounted) return;
  final pick = await openSheet<List<int>?>(context, title: 'Payout account', builder: (c) => Column(children: [
    for (final r in rows) ListTile(key: ValueKey('channel-${hexOf(r['id'])}'), contentPadding: const EdgeInsets.symmetric(horizontal: 4), leading: Icon(now.channel != null && hexOf(now.channel) == hexOf(r['id']) ? Icons.radio_button_checked : Icons.radio_button_unchecked), title: Text('Payout account ${r['number']}'), subtitle: Text('${r['name']}'), onTap: () => Navigator.of(c).pop(r['id'] as List<int>)),
  ]));
  if (pick == null) return;
  s.sync.act('payset', 'channel', PaysetChannel(channel: pick), what: 'Chose the payout account', local: (l) => upd(l, s.db, 'payset', {'id': bytesOf(s.id), 'channel': pick, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('Payout account chosen.', offline: !s.sync.online);
}

/// The Settings place in Finance.
class FinanceSettingsTab extends StatelessWidget {
  const FinanceSettingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<FinanceSettings>(
      tables: const {'settings', 'payrules', 'loanlimits', 'payset', 'channels', 'users', 'pay'},
      query: (db, s) => financeSettings(db),
      builder: (context, v) {
        final canCur = s.access.owner || s.access.anywhere('settings', 'currency');
        final canZone = s.access.owner || s.access.anywhere('settings', 'zone');
        final zoneName = v.zone == null ? "From the school's country" : (africanZones.where((z) => z.$1 == v.zone).map((z) => z.$1).firstOrNull ?? v.zone!);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (s.access.owner)
            Group(title: 'Small school', top: 18, children: [
              Item(
                icon: Icons.person_outline,
                tint: v.relaxed ? Tint.amber : Tint.muted,
                title: 'One person may do every step',
                meta: 'For a small school. Normally the person who asks, the person who approves and the person who pays must be different.',
                trailing: Switch(key: const Key('relax-switch'), value: v.relaxed, onChanged: (on) => switchRelax(context, on)),
              ),
            ]),
          ..._advanceAndLoanLimits(context, s),
          ..._payouts(context, s),
          Group(title: 'Money and time', top: 18, children: [
            Item(icon: Icons.payments_outlined, title: 'Currency', meta: v.currency ?? s.currency, chevron: canCur, onTap: canCur ? () => editCurrency(context, v.currency) : null),
            Item(icon: Icons.schedule, title: 'Time zone', meta: zoneName, chevron: canZone, onTap: canZone ? () => editZone(context, v.zone) : null),
          ]),
        ]);
      },
    );
  }
}

// ---------- sections: advances, loans, M-Pesa payouts ----------

String _shillings(SchoolCtx s, int cents) => cents == 0 ? 'No limit' : plainCash(s.cash(cents));

List<Widget> _advanceAndLoanLimits(BuildContext context, SchoolCtx s) {
  final rules = PayRules.of(s.db);
  final canRules = s.access.anywhere('payrules', 'set');
  final months = s.db.hasTable('loanlimits') ? ((s.db.first('SELECT months FROM loanlimits WHERE id = ?', [bytesOf(s.id)])?['months'] as int?) ?? 3) : 3;
  final canMonths = s.access.anywhere('loanlimits', 'set');
  final canExcept = s.access.anywhere('loanlimits', 'except');
  final exceptions = s.db.hasTable('loanlimits') ? s.db.select('SELECT l.*, u.name AS name FROM loanlimits l LEFT JOIN users u ON u.id = l.user WHERE l.user IS NOT NULL ORDER BY u.name') : const <Map<String, Object?>>[];
  return [
    Group(title: 'Advances limit', top: 18, children: [
      Item(
        key: const Key('set-advance-limit'),
        icon: Icons.request_quote_outlined,
        title: 'Up to ${rules.capWords} outstanding',
        meta: 'A soft limit. A staff member may ask for more, and finance is shown the numbers and must give a reason to approve it. Then it shows as "Over limit". ${canRules ? '' : 'Only finance changes this.'}',
        chevron: canRules,
        onTap: canRules ? () => editRules(context, rules) : null,
      ),
    ]),
    Group(title: 'Loan limit', top: 18, children: [
      Item(
        key: const Key('set-loan-limit'),
        icon: Icons.account_balance_outlined,
        title: '$months ${months == 1 ? 'month' : 'months'} of basic pay',
        meta: 'The most a person may have outstanding in loans. A loan above it cannot be approved until ${canMonths ? 'you raise it, or agree to more for that person' : 'an owner raises it, or agrees to more for that person'}. ${canMonths ? '' : 'Only an owner changes this.'}',
        chevron: canMonths,
        onTap: canMonths ? () => setLoanMonths(context, months) : null,
      ),
    ]),
    Group(
      title: 'Agreed to more for one person',
      top: 18,
      empty: canExcept ? 'Nobody has an exception. Add one when a loan above the limit is right for one person.' : null,
      children: [
        for (final e in exceptions)
          Item(
            key: ValueKey('exception-${hexOf(e['id'])}'),
            icon: Icons.person_outline,
            title: '${e['name'] ?? 'Someone'} · up to ${plainCash(s.cash(e['amount'] as int?))}',
            meta: e['reason'] != null ? '${e['reason']}' : 'The reason is seen by finance and owners.',
            action: canExcept ? 'Remove' : null,
            onAction: () => removeLoanException(context, e, '${e['name'] ?? 'This person'}'),
          ),
        if (canExcept) Item(key: const Key('add-exception'), icon: Icons.add, title: 'Agree to more for someone', meta: 'Owners only. The reason is kept.', onTap: () => exceptLoanLimit(context)),
      ],
    ),
  ];
}

List<Widget> _payouts(BuildContext context, SchoolCtx s) {
  final a = s.access;
  if (!s.db.hasTable('payset') || !(a.anywhere('payset', 'view') || a.owner)) return const [];
  final set = payoutSettings(s.db);
  final owner = a.owner || a.anywhere('payset', 'enable');
  final canPause = a.anywhere('payset', 'pause');
  final canLimits = a.anywhere('payset', 'limits');
  final canChannel = a.anywhere('payset', 'channel');
  final channel = set.channel == null ? null : s.db.first('SELECT number, name FROM channels WHERE id = ?', [set.channel]);
  return [
    Group(title: 'M-Pesa payouts', top: 18, children: [
      Item(
        key: const Key('payouts-switch'),
        icon: Icons.send_outlined,
        tint: set.enabled ? Tint.teal : Tint.muted,
        title: set.enabled ? 'M-Pesa payouts are on' : 'M-Pesa payouts are off',
        meta: owner ? 'Pay salaries, advances and loans to staff by M-Pesa. Off until an owner switches it on.' : 'Only an owner switches this on or off. You can still pay by hand.',
        trailing: Switch(key: const Key('payouts-enabled'), value: set.enabled, onChanged: owner ? (on) => switchPayouts(context, on, set) : null),
      ),
      Item(
        key: const Key('payout-account'),
        icon: Icons.account_balance_outlined,
        title: 'Payout account',
        meta: channel == null ? 'Not chosen yet. Add it under Payment details, then choose it here.' : 'Payout account ${channel['number']} · ${channel['name']}',
        chevron: canChannel,
        onTap: canChannel ? () => chooseChannel(context, set) : null,
      ),
      Item(
        key: const Key('payout-limits'),
        icon: Icons.tune,
        title: 'Limits',
        meta: 'One payment: ${_shillings(s, set.per)} · One day: ${_shillings(s, set.day)}',
        chevron: canLimits,
        onTap: canLimits ? () => editPayoutLimits(context, set) : null,
      ),
      Item(
        key: const Key('payouts-pause'),
        icon: Icons.pause_circle_outline,
        tint: set.paused ? Tint.amber : Tint.muted,
        title: set.paused ? 'Sending is paused' : 'Sending is not paused',
        meta: set.paused ? (a.owner ? 'Nothing is sent until you resume it.' : 'Nothing is sent. Only an owner resumes it.') : 'Pause stops all sending at once. Anyone who handles payouts may pause it.',
        trailing: Switch(key: const Key('payouts-paused'), value: set.paused, onChanged: canPause && (!set.paused || a.owner) ? (p) => switchPause(context, p) : null),
      ),
      Item(
        key: const Key('payout-balance'),
        icon: Icons.account_balance_wallet_outlined,
        title: 'Last known balance',
        right: set.balance == null ? 'Not known' : plainCash(s.cash(set.balance)),
        meta: set.balanceAt == null ? 'The school asks Safaricom from time to time.' : 'As of ${when(set.balanceAt)}',
      ),
    ]),
  ];
}

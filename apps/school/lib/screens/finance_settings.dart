// Finance settings: the small-school switch (one person may do every step), the currency and the time zone.
// Same pattern as records_settings.dart: the change shows at once and is put back if the school refuses it.
// Each action changes only its own column, so one setting never clears another.

import 'package:eduxal_core/eduxal_core.dart' show ExSwitch, LucideIcons, toast;
import 'package:eduxal_school/ui/icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Access;
import '../data/days.dart' show readDays;
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'mpesa.dart' show openChannels;
import 'records_kit.dart';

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

bool canSetFinanceSettings(Access a) => a.owner || a.anywhere('settings', 'currency') || a.anywhere('settings', 'zone') || a.anywhere('channels', 'manage');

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
      Ask('pick', 'Common zones', optional: true, options: [('country', "From the school's country"), ...africanZones], initial: africanZones.any((z) => z.$1 == now) ? now! : 'country'),
      Ask('name', 'Or type a name', optional: true, hint: 'Africa/Nairobi', initial: africanZones.any((z) => z.$1 == now) ? '' : (now ?? '')),
    ],
    action: 'Save',
  );
  if (r == null) return;
  final typed = r['name']!.trim();
  final z = typed.isNotEmpty ? typed : (r['pick'] == 'country' ? '' : r['pick']!);
  if (z == (now ?? '')) return;
  s.sync.act('settings', 'zone', SettingsZone(zone: z.isEmpty ? null : z), what: z.isEmpty ? 'Time zone: from the school\'s country' : 'Time zone: $z', local: (l) => l.put('settings', _row(s, {'zone': z.isEmpty ? null : z})));
  done('Time zone saved.', offline: !s.sync.online);
}

/// The Finance section of the school's settings.
class FinanceSettingsTab extends StatelessWidget {
  const FinanceSettingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(FinanceSettings, Map<String, Object?>?)>(
      tables: const {'settings', 'channels'},
      query: (db, s) => (financeSettings(db), db.first('SELECT kind, number FROM channels WHERE provider = 0 AND status = 2 ORDER BY "primary" DESC LIMIT 1')),
      builder: (context, d) {
        final (v, ch) = d;
        final canCur = s.access.owner || s.access.anywhere('settings', 'currency');
        final canZone = s.access.owner || s.access.anywhere('settings', 'zone');
        final zoneName = v.zone == null ? "From the school's country" : (africanZones.where((z) => z.$1 == v.zone).map((z) => z.$1).firstOrNull ?? v.zone!);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Group(title: 'Finance', top: 22, children: [
            if (s.access.anywhere('channels', 'manage'))
              Item(
                icon: LucideIcons.creditCard,
                tint: ch == null ? Tint.amber : Tint.teal,
                title: 'M-Pesa',
                meta: ch == null ? 'Add the paybill or till guardians pay into' : '${ch['kind'] == 1 ? 'Till' : 'Paybill'} ${ch['number']}',
                chevron: true,
                onTap: () => openChannels(context),
              ),
            if (s.access.owner)
              Item(
                icon: Icons.person_outline,
                tint: v.relaxed ? Tint.amber : Tint.muted,
                title: 'One person may do every step',
                meta: 'For a small school. Normally the person who asks, the person who approves and the person who pays must be different.',
                trailing: ExSwitch(value: v.relaxed, onChanged: (on) => switchRelax(context, on)),
              ),
            Item(icon: Icons.payments_outlined, title: 'Currency', meta: v.currency ?? s.currency, chevron: canCur, onTap: canCur ? () => editCurrency(context, v.currency) : null),
            Item(icon: Icons.schedule, title: 'Time zone', meta: zoneName, chevron: canZone, onTap: canZone ? () => editZone(context, v.zone) : null),
          ]),
        ]);
      },
    );
  }
}

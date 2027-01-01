// Settings > School: who the school is (its name, logo and type, as Eduxal keeps them), the days it teaches and its time zone.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../online/online_data.dart' show schoolKind;
import '../screens/finance_settings.dart' show africanZones, editZone, financeSettings;
import '../screens/office_days.dart' show editTeachingDays;
import '../session.dart';
import '../ui/kit.dart';
import '../ui/logo.dart';
import '../ui/scope.dart';
import 'settings_page.dart';

class SchoolPart extends StatelessWidget {
  const SchoolPart({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final info = _info(s.id);
    final country = _countries[info?['country'] as String?] ?? (info?['country'] as String?);
    final kindNumber = info == null ? null : schoolKind(s.id, s.sync.ready);
    final kind = kindNumber == null ? null : schoolKindName(kindNumber);
    return SchoolWatch<({int days, String? zone})>(
      tables: const {'settings'},
      query: (db, s) => (days: readDays(db), zone: financeSettings(db).zone),
      builder: (context, d) {
        final canDays = a.anywhere('settings', 'days'), canZone = a.owner || a.anywhere('settings', 'zone');
        final zoneName = d.zone == null ? "From the school's country" : (africanZones.where((z) => z.$1 == d.zone).map((z) => z.$2).firstOrNull ?? d.zone!);
        return SettingsPage(
          children: [
            Group(
              title: 'The school',
              top: 0,
              children: [
                Item(
                  icon: Icons.apartment_outlined,
                  leading: SchoolLogo(name: s.name, id: info == null ? null : s.id, size: 40),
                  title: s.name,
                  meta: [if (kind != null) '$kind school', ?country].join(' · '),
                ),
              ],
            ),
            Group(
              title: 'Days and time',
              top: 22,
              children: [
                Item(
                  key: const Key('settings-days'),
                  icon: Icons.date_range_outlined,
                  title: 'Teaching days',
                  meta: daysWords(d.days),
                  chevron: canDays,
                  onTap: canDays ? () => editTeachingDays(context, d.days) : null,
                ),
                Item(key: const Key('settings-zone'), icon: Icons.schedule, title: 'Time zone', meta: zoneName, chevron: canZone, onTap: canZone ? () => editZone(context, d.zone) : null),
              ],
            ),
            if (!canDays && !canZone) const Padding(padding: EdgeInsets.only(top: 14), child: Note('You can read these. Only the people who keep the school\'s settings can change them.', tint: Tint.muted)),
          ],
        );
      },
    );
  }
}

/// What the user file says of this school; null where there is no signed-in user (a page shown by itself in a test).
Map<String, Object?>? _info(String id) {
  try {
    return session.user.school(id);
  } catch (_) {
    return null;
  }
}

const _countries = {'KE': 'Kenya', 'UG': 'Uganda', 'TZ': 'Tanzania', 'SO': 'Somalia', 'ET': 'Ethiopia', 'NG': 'Nigeria', 'GH': 'Ghana', 'ZA': 'South Africa', 'RW': 'Rwanda'};

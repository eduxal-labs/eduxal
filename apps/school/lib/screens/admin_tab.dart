// Administration (the old School section, renamed): Settings, Health, Discipline, History, and nothing else. Phones give it a
// bottom bar of its own, wide screens Segments at the top (places.dart).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../settings/academic_settings.dart' show academicSettings;
import '../idcard/idcard_settings.dart' show IdCardSettingsPage, mayChangeIdCard;
import '../testing/generated_page.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'audit_page.dart' show AuditPage;
import 'finance_settings.dart' show FinanceSettingsTab, canSetFinanceSettings;
import 'office_discipline.dart';
import 'office_health.dart';
import 'places.dart';
import 'records_settings.dart' show BoardingSwitch;

/// The Administration menu: its tabs, for this person.
class AdminPlace extends StatelessWidget {
  const AdminPlace({super.key, this.at});
  final PlaceAt? at;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return PlaceFrame(
      dest: 'admin',
      at: at,
      tabs: adminTabsFor(s.access),
      build: (context, tab, sub, arg) => switch (tab) {
        'health' => const HealthArea(),
        'discipline' => const DisciplineArea(),
        'history' => const AuditPage(),
        _ => const SettingsTab(),
      },
    );
  }
}

/// Settings: the school's on/off settings, finance settings, the student ID card and, in a Test school, what Generate made.
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    return SectionPage(
      children: [
        const Heading('Settings', quiet: true),
        BoardingSwitch(top: wide ? 18 : 12),
        if (canSetFinanceSettings(s.access)) const FinanceSettingsTab(),
        // a place for the academic settings until the Settings place has them (lib/settings/academic_settings.dart is what it shows)
        if (academicSettings(context).isNotEmpty) Group(title: 'Academics', top: 22, children: academicSettings(context)),
        if (mayChangeIdCard(s))
          Group(
            title: 'Student ID',
            top: 22,
            children: [Item(icon: LucideIcons.idCard, title: 'Student ID card', meta: 'The design and colours of the card', chevron: true, onTap: () => go(context, const IdCardSettingsPage()))],
          ),
        // Test schools, owners only: what Generate made, with Undo and Clear all
        if (s.access.owner && s.access.test)
          Group(
            title: 'Test school',
            top: 22,
            children: [Item(icon: LucideIcons.wandSparkles, title: 'Generated', meta: 'What was made, with Undo', chevron: true, onTap: () => go(context, const GeneratedPage()))],
          ),
      ],
    );
  }
}

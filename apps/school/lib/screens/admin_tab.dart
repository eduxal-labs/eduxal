// Administration (the old School section, renamed): Health, Discipline, History, and nothing else (the school's settings are in their own place,
// lib/settings). Phones give it a bottom bar of its own, wide screens Segments at the top (places.dart).

import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/scope.dart';
import 'audit_page.dart' show AuditPage;
import 'office_discipline.dart';
import 'office_health.dart';
import 'places.dart';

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
        _ => const AuditPage(),
      },
    );
  }
}

// Office > Roles and access. (to build: see app-design/mock-src screens 'o.roles' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class RolesArea extends StatelessWidget {
  const RolesArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Roles and access')]);
}

AreaSummary rolesSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devRoles(BuildContext c, SchoolCtx s, String key) {}

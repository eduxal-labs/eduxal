// Office > Health. (to build: see app-design/mock-src screens 'o.health' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class HealthArea extends StatelessWidget {
  const HealthArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Health')]);
}

AreaSummary healthSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devHealth(BuildContext c, SchoolCtx s, String key) {}

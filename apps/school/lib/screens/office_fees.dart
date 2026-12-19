// Office > Fees. (to build: see app-design/mock-src screens 'o.fees' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class FeesArea extends StatelessWidget {
  const FeesArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Fees')]);
}

AreaSummary feesSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devFees(BuildContext c, SchoolCtx s, String key) {}

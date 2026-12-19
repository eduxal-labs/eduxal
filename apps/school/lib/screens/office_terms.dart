// Office > Terms and timetable. (to build: see app-design/mock-src screens 'o.terms' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class TermsArea extends StatelessWidget {
  const TermsArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Terms and timetable')]);
}

AreaSummary termsSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devTerms(BuildContext c, SchoolCtx s, String key) {}

// Office > Exams and reports. (to build: see app-design/mock-src screens 'o.exams' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class ExamsArea extends StatelessWidget {
  const ExamsArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Exams and reports')]);
}

AreaSummary examsSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devExams(BuildContext c, SchoolCtx s, String key) {}

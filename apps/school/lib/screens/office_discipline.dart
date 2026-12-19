// Office > Discipline. (to build: see app-design/mock-src screens 'o.discipline' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class DisciplineArea extends StatelessWidget {
  const DisciplineArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Discipline')]);
}

AreaSummary disciplineSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devDiscipline(BuildContext c, SchoolCtx s, String key) {}

// Office > Students. (to build: see app-design/mock-src screens 'o.students' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class StudentsArea extends StatelessWidget {
  const StudentsArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Students')]);
}

AreaSummary studentsSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devStudents(BuildContext c, SchoolCtx s, String key) {}

/// One student (staff view).
void openStudentPage(BuildContext context, String student) {}

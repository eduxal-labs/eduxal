// Office > People. (to build: see app-design/mock-src screens 'o.people' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class PeopleArea extends StatelessWidget {
  const PeopleArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('People')]);
}

AreaSummary peopleSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devPeople(BuildContext c, SchoolCtx s, String key) {}

/// One staff member.
void openPersonPage(BuildContext context, String user) {}

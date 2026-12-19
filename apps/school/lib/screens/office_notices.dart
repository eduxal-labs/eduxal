// Office > Notices. (to build: see app-design/mock-src screens 'o.notices' and requirements.md section 8)

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';

class NoticesArea extends StatelessWidget {
  const NoticesArea({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Notices')]);
}

AreaSummary noticesSummary(SchoolCtx s) => const AreaSummary('');

/// START screens for this area.
void devNotices(BuildContext c, SchoolCtx s, String key) {}

import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';

class SchoolTab extends StatelessWidget {
  const SchoolTab({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('School')]);
}

/// Read a notice (marks it read).
void openNotice(BuildContext context, String notice) {}

/// Latest notices (rail on Today, School tab).
class NoticesGroup extends StatelessWidget {
  const NoticesGroup({super.key, this.top = 22, this.limit});
  final double top;
  final int? limit;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// START screens for this section (e.g. sunrise/children/report).
void dev(BuildContext c, SchoolCtx s, String key) {}

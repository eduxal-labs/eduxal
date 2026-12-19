import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Classes')]);
}

/// Take the register for a stream today.
void openRegister(BuildContext context, String stream) {}

/// Review AI marks for an assessment, homework or paper.
void openReview(BuildContext context, String item) {}

/// Scan papers for an assessment or homework.
void openScan(BuildContext context, String item) {}

/// Write report comments for a stream.
void openComments(BuildContext context, String stream) {}

/// One stream's page.
void openStream(BuildContext context, String stream) {}

/// START screens for this section (e.g. sunrise/children/report).
void dev(BuildContext c, SchoolCtx s, String key) {}

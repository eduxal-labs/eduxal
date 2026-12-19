import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';

class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionPage(children: [Heading('Children')]);
}

/// Pay sheet for an invoice (or the first unpaid one of the user's children).
void openPay(BuildContext context, {String? invoice}) {}

/// One child's page (guardian view).
void openChild(BuildContext context, String student) {}

/// Approve a transfer for a child.
void openTransfer(BuildContext context, String student) {}

/// Round chips to switch child (single page and Children section on phones).
class ChildChips extends StatelessWidget {
  const ChildChips({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The selected child's summary tiles and sections (used by the single page).
class ChildSummary extends StatelessWidget {
  const ChildSummary({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// START screens for this section (e.g. sunrise/children/report).
void dev(BuildContext c, SchoolCtx s, String key) {}

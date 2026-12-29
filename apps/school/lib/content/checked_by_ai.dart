// "Checked by AI": a lesson or question the AI checked and published without the three approvals from people (`checked_by: 'ai'` in
// the topic list). Teachers and staff see a small plain label wherever lessons and questions are listed or opened, in every school.
// Students and guardians do not: they have no use for it and no way to act on it (the same people who see no Comment button).
// It is not the Test school's "Not reviewed" label (unreviewed.dart): that one is for lessons nobody has reviewed in a Test school.
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'comments.dart' show mayComment;
import 'store.dart';
import 'unreviewed.dart';

const checkedByAiLabel = 'Checked by AI';

/// Teachers, heads, owners and anyone who sets work: not a student or a guardian.
bool seesCheckedByAi(SchoolCtx s) => mayComment(s) || s.access.anywhere('assessments', 'create') || s.access.anywhere('homeworks', 'set') || s.access.hasClasses;

bool showCheckedByAi(SchoolCtx s, bool checked) => checked && seesCheckedByAi(s);

/// The tag of a row in a list: "Not reviewed" (Test school), "Checked by AI", both, or nothing.
String? contentTag(SchoolCtx s, {required bool unreviewed, required bool checkedByAi}) {
  final parts = [?unreviewedTag(s, unreviewed), if (showCheckedByAi(s, checkedByAi)) checkedByAiLabel];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The small label as a pill (nothing when it was not checked by the AI, or for a student or guardian).
class CheckedByAiPill extends StatelessWidget {
  const CheckedByAiPill({super.key, required this.checked});
  final bool checked;
  @override
  Widget build(BuildContext context) => showCheckedByAi(School.of(context), checked) ? const Pill(checkedByAiLabel, tint: Tint.amber) : const SizedBox.shrink();
}

/// The same for an open lesson, which only knows its id and version: asks the topic lists kept on this device.
class LessonCheckedByAi extends StatelessWidget {
  const LessonCheckedByAi({super.key, required this.store, required this.id, required this.version});
  final ContentStore store;
  final String id;
  final String version;
  @override
  Widget build(BuildContext context) {
    if (!seesCheckedByAi(School.of(context))) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: store.isCheckedByAi(id, version),
      builder: (context, snap) => CheckedByAiPill(checked: snap.data == true),
    );
  }
}

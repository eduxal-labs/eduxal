// Questions and lessons System has not reviewed yet, in a Test school. The school puts them in the normal topic list, each with
// `unreviewed: true`; they show a small label wherever approved ones show. A paper that used an unreviewed question tells the
// school which versions, so it can be printed again whatever the school becomes later. An ordinary school never shows the label.
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'store.dart';

/// The label every such question or lesson carries where it is shown.
const unreviewedLabel = 'Not reviewed';

/// The label to put on something: only in a Test school, only when it is not reviewed.
bool showUnreviewed(SchoolCtx s, bool unreviewed) => unreviewed && s.access.test;

/// The small label, as a row tag.
String? unreviewedTag(SchoolCtx s, bool unreviewed) => showUnreviewed(s, unreviewed) ? unreviewedLabel : null;

/// The small label as a pill (nothing when the item is reviewed or the school is not a Test school).
class UnreviewedPill extends StatelessWidget {
  const UnreviewedPill({super.key, required this.unreviewed});
  final bool unreviewed;
  @override
  Widget build(BuildContext context) => showUnreviewed(School.of(context), unreviewed) ? const Pill(unreviewedLabel, tint: Tint.amber) : const SizedBox.shrink();
}

/// Tell the school which unreviewed versions the papers used (a Test school only: an ordinary school is never given any).
Future<void> pinUnreviewed(SchoolCtx s, Iterable<dynamic> papers) async {
  if (!s.access.test) return;
  final used = <String, Map<String, String>>{};
  for (final p in papers) {
    for (final q in p.questions) {
      if (q.unreviewed as bool) used['${q.id}/${q.version}'] = {'question': q.id as String, 'version': q.version as String};
    }
  }
  if (used.isNotEmpty) await api.testCall(s.id, 'POST', 'unreviewed/pin', {'questions': used.values.toList()});
}

/// The label above a question that only has its id (practice): looks the question up in the topic lists kept on this device.
class UnreviewedQuestionTag extends StatelessWidget {
  const UnreviewedQuestionTag({super.key, required this.store, required this.question});
  final ContentStore store;
  final String question;
  @override
  Widget build(BuildContext context) {
    if (!School.of(context).access.test) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: store.isUnreviewed(question),
      builder: (context, snap) => snap.data == true ? const Padding(padding: EdgeInsets.only(bottom: 8), child: Align(alignment: Alignment.centerLeft, child: Pill(unreviewedLabel, tint: Tint.amber))) : const SizedBox.shrink(),
    );
  }
}

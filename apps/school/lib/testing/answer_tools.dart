// Marking Accuracy and made-up papers for the exam or assessment they are about, in a Test school (for its owner only).
// Shows nothing anywhere else, and nothing when no answer set belongs to this piece of work.
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'accuracy.dart';
import 'make.dart';
import 'test_school.dart' show TestCall;

/// The answer sets whose paper is one of [items] (the piece of work, or its papers): each opens Accuracy, or the page that
/// fills in the papers.
class AnswerTools extends StatefulWidget {
  const AnswerTools({super.key, required this.items, this.call});
  final Set<String> items;

  /// For tests: a stand-in for the school.
  final TestCall? call;
  @override
  State<AnswerTools> createState() => _AnswerToolsState();
}

class _AnswerToolsState extends State<AnswerTools> {
  List<({String id, String title})>? sets;
  bool _asked = false;

  TestCall _call(SchoolCtx s) => widget.call ?? MakeService.of(s.id).call;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = School.maybeOf(context);
    if (_asked || s == null || !s.access.owner || !s.access.test) return;
    _asked = true;
    _load(s);
  }

  Future<void> _load(SchoolCtx s) async {
    final call = _call(s);
    try {
      final list = ((await call('GET', 'sets'))['items'] as List? ?? const []).cast<Map<String, dynamic>>();
      final mine = <({String id, String title})>[];
      for (final x in list.take(30)) {
        final view = await call('GET', 'sets/${x['id']}');
        if (widget.items.contains('${view['item']}')) mine.add((id: '${x['id']}', title: '${x['title'] ?? 'Answer set'}'));
      }
      if (mounted) setState(() => sets = mine);
    } catch (_) {
      // an older school, or no connection: nothing to show
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.maybeOf(context);
    final mine = sets;
    if (s == null || !s.access.owner || !s.access.test || mine == null || mine.isEmpty) return const SizedBox.shrink();
    final call = _call(s);
    return Group(
      title: 'Marking tests',
      children: [
        for (final x in mine) ...[
          Item(icon: LucideIcons.target, title: 'Accuracy', meta: x.title, chevron: true, onTap: () => go(context, AccuracyPage(call: call, set: x.id))),
          Item(icon: LucideIcons.pencilLine, title: 'Fill in', meta: 'Hand in made-up papers for ${x.title}', chevron: true, onTap: () => go(context, FillPapersPage(call: call, set: x.id, school: s))),
        ],
      ],
    );
  }
}

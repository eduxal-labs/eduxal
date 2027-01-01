// "Add drawn pictures": in a Test school, students who have no picture get a drawn one (the school decides who may: students with no
// photo, no account of their own and no guardian with a real phone number). All of them, or the ones chosen here. Beside the other Test tools.
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'test_school.dart' show TestCall;

/// The words for what the school answered.
String drawnPicturesWords(int added, int skipped) {
  if (added == 0 && skipped == 0) return 'Nobody needed a picture.';
  final done = added == 0 ? 'No picture added' : added == 1 ? 'One picture added' : '$added pictures added';
  return skipped == 0 ? '$done.' : '$done; ${skipped == 1 ? 'one student' : '$skipped students'} could not have one.';
}

class DrawnPictures extends StatefulWidget {
  const DrawnPictures({super.key, this.call});

  /// For tests: how to reach the school; otherwise its own Test tools.
  final TestCall? call;
  @override
  State<DrawnPictures> createState() => _DrawnPicturesState();
}

class _DrawnPicturesState extends State<DrawnPictures> {
  int? missing;
  bool busy = false;
  late final TestCall _call;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final id = School.of(context).id;
    _call = widget.call ?? (m, p, [b]) => api.testCall(id, m, p, b);
    _count();
  }

  Future<void> _count() async {
    try {
      final r = await _call('GET', 'portraits');
      if (mounted) setState(() => missing = (r['missing'] as num?)?.toInt());
    } catch (_) {
      if (mounted) setState(() => missing = null);
    }
  }

  Future<void> _add(List<String>? students) async {
    setState(() => busy = true);
    try {
      final r = await _call('POST', 'portraits', students == null ? const {} : {'students': students});
      done(drawnPicturesWords((r['added'] as num?)?.toInt() ?? 0, (r['skipped'] as num?)?.toInt() ?? 0));
    } catch (_) {
      toast('The pictures could not be added. Try again with a connection.', bad: true);
    }
    if (mounted) setState(() => busy = false);
    await _count();
  }

  Future<void> _choose() async {
    final s = School.of(context);
    final rows = s.db.select('SELECT id, name FROM students WHERE photo IS NULL AND user IS NULL ORDER BY name LIMIT 500');
    final pick = await openSheet<List<String>>(
      context,
      title: 'Choose students',
      scrolls: false,
      builder: (_) => _Choose(rows: [for (final r in rows) (hexOf(r['id'] as List<int>), '${r['name']}')]),
    );
    if (pick != null && pick.isNotEmpty) await _add(pick);
  }

  @override
  Widget build(BuildContext context) {
    final n = missing;
    final online = School.maybeOf(context)?.sync.onlineNow.value ?? true;
    return Group(
      title: 'Pictures',
      children: [
        Item(
          key: const Key('drawnAll'),
          icon: LucideIcons.imagePlus,
          title: 'Add drawn pictures',
          meta: n == null ? 'Needs a connection' : n == 0 ? 'Every student has a picture' : n == 1 ? 'One student has no picture' : '$n students have no picture',
          action: n == null || n == 0 ? null : 'Add to all',
          onAction: busy || !online || n == null || n == 0 ? null : () => _add(null),
        ),
        if (n != null && n > 0) Item(key: const Key('drawnChoose'), icon: LucideIcons.listChecks, title: 'Choose students', meta: 'Only some of them', chevron: true, onTap: busy || !online ? null : _choose),
      ],
    );
  }
}

class _Choose extends StatefulWidget {
  const _Choose({required this.rows});
  final List<(String, String)> rows;
  @override
  State<_Choose> createState() => _ChooseState();
}

class _ChooseState extends State<_Choose> {
  final chosen = <String>{};

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (id, name) in widget.rows)
              Item(
                icon: chosen.contains(id) ? LucideIcons.squareCheck : LucideIcons.square,
                title: name,
                selected: chosen.contains(id),
                onTap: () => setState(() => chosen.contains(id) ? chosen.remove(id) : chosen.add(id)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: chosen.isEmpty ? null : () => Navigator.of(context).pop(chosen.toList()), child: Text(chosen.isEmpty ? 'Add pictures' : 'Add ${chosen.length}')),
    ],
  );
}

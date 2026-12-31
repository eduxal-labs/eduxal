// A family's page of their child's progress: only what the report cards say, in kind words, with nobody else's marks, names or positions
// beyond what the report card itself shows.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/kit.dart';
import '../../ui/pdf_preview.dart';
import '../../ui/scope.dart';
import '../load.dart';
import '../pdf.dart';
import '../rights.dart';
import 'env.dart';
import 'part_student.dart';

Future<void> openProgress(BuildContext context, String student) => go<void>(context, ChildProgressPage(student: student));

class ChildProgressPage extends StatefulWidget {
  const ChildProgressPage({super.key, required this.student});
  final String student;
  @override
  State<ChildProgressPage> createState() => _ChildProgressPageState();
}

class _ChildProgressPageState extends State<ChildProgressPage> {
  Ctx? _c;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = School.of(context);
    final an = Analytics.of(s.db);
    an.datasetLater().then((_) {
      if (!mounted) return;
      setState(() => _c = Ctx(s, an, an.keep('reach|${s.me}|${identityHashCode(s.access)}', () => reachOf(s.access, an.dataset))));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const DrillPage(title: 'Progress', children: [SizedBox(height: 40), Center(child: CircularProgressIndicator())]);
    if (!c.reach.ownChild(widget.student)) return const DrillPage(title: 'Progress', children: [Note('You may see the progress of your own children only.', tint: Tint.muted)]);
    final name = c.ds.student(widget.student)?.name ?? '';
    final env = Env(c, Sel(student: widget.student), (_, {tab}) {}, PageTab.student);
    return DrillPage(
      title: 'Progress',
      subtitle: name,
      actions: [
        IconButton(
          tooltip: 'Print or save as PDF',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(LucideIcons.printer),
          onPressed: () => openPdfPreview(context, title: 'Progress sheet', file: 'progress.pdf', make: () => studentSheet(env, widget.student, c.s.name, family: true)),
        ),
      ],
      children: [FamilyAnalysis(c: c, student: widget.student), const SizedBox(height: 24)],
    );
  }
}


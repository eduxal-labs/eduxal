// "Generated": what has been made in this Test school, with Undo for each and Clear all. Reached from the school's settings
// page (Test schools, owners only).
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'drawn_pictures.dart';
import 'make.dart';

class GeneratedPage extends StatefulWidget {
  const GeneratedPage({super.key, this.service});

  /// For tests: the service to use; otherwise the school's own.
  final MakeService? service;
  @override
  State<GeneratedPage> createState() => _GeneratedPageState();
}

class _GeneratedPageState extends State<GeneratedPage> {
  MakeService? _svc;
  List<MadeItem>? items;
  String? error;
  bool busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_svc != null) return;
    _svc = widget.service ?? MakeService.of(School.of(context).id);
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await _svc!.made();
      if (mounted) {
        setState(() {
          items = l;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = makeWords(e));
    }
  }

  Future<void> _undo(MadeItem m) async {
    setState(() => busy = true);
    await _svc!.undo(m.run);
    if (mounted) setState(() => busy = false);
    await _load();
  }

  Future<void> _clear() async {
    if (!await confirm(context, title: 'Take back everything generated?', body: 'Every made-up row in this Test school goes. What was entered by hand stays.', yes: 'Clear', danger: true)) return;
    setState(() => busy = true);
    await _svc!.clear();
    if (mounted) setState(() => busy = false);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = items;
    final online = School.maybeOf(context)?.sync.onlineNow.value ?? true;
    return DrillPage(
      title: 'Generated',
      subtitle: 'Made-up rows in this Test school',
      children: [
        if (!online) const Padding(padding: EdgeInsets.only(top: 12), child: Note('This needs a connection.', tint: Tint.amber, icon: LucideIcons.wifiOff)),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(error!, tint: Tint.red, icon: Icons.error_outline)),
        const DrawnPictures(),
        if (l == null && error == null) const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: ExSpinner())),
        if (l != null && l.isEmpty) const EmptyPage(icon: LucideIcons.wandSparkles, title: 'Nothing generated yet', body: 'Use + on a page and choose Generate.'),
        if (l != null && l.isNotEmpty) ...[
          Group(
            title: 'Runs',
            count: l.length,
            children: [
              for (final m in l)
                Item(
                  icon: LucideIcons.wandSparkles,
                  title: m.label,
                  meta: [if (!m.done) 'Not finished', plural(m.made, 'row'), if (m.created > 0) ago(m.created)].join(' · '),
                  action: 'Undo',
                  onAction: busy || !online ? null : () => _undo(m),
                ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton(key: const Key('clearAll'), onPressed: busy || !online ? null : _clear, child: const Text('Clear all')),
        ],
      ],
    );
  }
}

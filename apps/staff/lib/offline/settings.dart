// Profile > "Save lessons offline": off by default. On, lessons, notes, questions, images, videos and files you open
// are kept on this device (up to a size limit) and open without a connection. Off, they are deleted.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'offline.dart';

String sizeText(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1 << 20) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  if (bytes < 1 << 30) return '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';
  return '${(bytes / (1 << 30)).toStringAsFixed(1)} GB';
}

class SaveOfflineGroup extends StatefulWidget {
  const SaveOfflineGroup({super.key});
  @override
  State<SaveOfflineGroup> createState() => _SaveOfflineGroupState();
}

class _SaveOfflineGroupState extends State<SaveOfflineGroup> {
  ReadCache get _c => offline.cache;

  @override
  void initState() {
    super.initState();
    _c.addListener(_r);
  }

  @override
  void dispose() {
    _c.removeListener(_r);
    super.dispose();
  }

  void _r() {
    if (mounted) setState(() {});
  }

  Future<void> _set(bool on) async {
    await ConsoleStore.setSaveLessons(_c, on);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final on = _c.saveContent;
    return Group(
      children: [
        Entry(
          icon: LucideIcons.download,
          title: 'Save lessons offline',
          label: on ? 'On · up to ${sizeText(_c.contentLimit)}' : 'Off · lessons load when you open them',
          chevron: false,
          onTap: () => _set(!on),
          trailing: Switch(value: on, onChanged: _set),
        ),
        if (on || _c.contentBytes > 0) Entry(icon: LucideIcons.hardDrive, title: 'Space used', value: sizeText(_c.contentBytes), chevron: false),
        if (_c.contentBytes > 0)
          Entry(
            icon: LucideIcons.trash2,
            title: 'Clear saved lessons',
            danger: true,
            onTap: () {
              _c.clearContent();
              setState(() {});
            },
          ),
      ],
    );
  }
}

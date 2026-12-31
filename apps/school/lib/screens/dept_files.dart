// The files of minutes and records, as the school lists them: tap one to see or save it; whoever may write adds and removes them.

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'dept_kit.dart';

/// A file of the minutes or of a record, as the school lists it.
typedef DeptFile = ({String id, String name, bool picture});

List<DeptFile> deptFilesOf(Object? json) {
  if (json is! String || json.isEmpty) return const [];
  try {
    return [
      for (final (i, x) in (jsonDecode(json) as List).indexed)
        if (x is Map && x['id'] is String)
          (
            id: x['id'] as String,
            name: (x['name'] as String?)?.trim().isNotEmpty == true ? x['name'] as String : 'File ${i + 1}',
            picture: '${x['type']}'.startsWith('image/'),
          ),
    ];
  } catch (_) {
    return const [];
  }
}

/// The files of the minutes ([kind] minutes) or of a record (records): tap one to see or save it; whoever may write adds and removes them.
class DeptFiles extends StatelessWidget {
  const DeptFiles({super.key, required this.kind, required this.of, required this.files, required this.may, this.top = 22});
  final String kind;
  final String of;
  final List<DeptFile> files;
  final bool may;
  final double top;

  /// Where the school keeps them: a quotation's files (kind quotes) are beside the department's.
  String get _base => kind == 'quotes' ? 'quotes/$of' : 'departments/$kind/$of';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Group(
      title: 'Files',
      top: top,
      empty: 'No file.',
      trailing: may ? DeptIcon(icon: Icons.attach_file, tooltip: 'Add a file', onPressed: () => _add(s)) : null,
      children: [
        for (final f in files)
          Item(
            icon: f.picture ? Icons.image_outlined : Icons.attach_file,
            title: f.name,
            onTap: () => _open(context, s, f),
            trailing: may ? DeptIcon(icon: Icons.delete_outline, tooltip: 'Remove ${f.name}', danger: true, onPressed: () => _remove(context, s, f)) : null,
          ),
      ],
    );
  }

  Future<void> _open(BuildContext context, SchoolCtx s, DeptFile f) async {
    if (!s.sync.online) return toast('Opening a file needs a connection.', bad: true);
    try {
      final bytes = await api.getFile(s.id, '$_base/${f.id}');
      if (!context.mounted) return;
      if (f.picture) {
        return await openSheet<void>(
          context,
          title: f.name,
          builder: (c) => ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 520),
            child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
          ),
        );
      }
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save ${f.name}', fileName: f.name, bytes: bytes);
      if (path == null) return;
      final out = File(path);
      if (!await out.exists() || await out.length() == 0) await out.writeAsBytes(bytes);
      done('Saved ${f.name}.');
    } catch (e) {
      toast('The file could not be fetched: ${errorText(e)}', bad: true);
    }
  }

  Future<void> _add(SchoolCtx s) async {
    if (!s.sync.online) return toast('Files are sent over a connection. Try again when you are online.', bad: true);
    final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp']);
    final f = r?.files.firstOrNull;
    if (f == null || f.bytes == null) return;
    final mime = switch ((f.extension ?? '').toLowerCase()) { 'pdf' => 'application/pdf', 'png' => 'image/png', 'webp' => 'image/webp', _ => 'image/jpeg' };
    try {
      await api.putFile(s.id, '$_base/${hexOf(newId())}?name=${Uri.encodeComponent(f.name)}', f.bytes!, mime);
      done('File added.');
    } catch (e) {
      toast('The file was not sent: ${errorText(e)}', bad: true);
    }
  }

  Future<void> _remove(BuildContext context, SchoolCtx s, DeptFile f) async {
    if (!s.sync.online) return toast('Removing a file needs a connection.', bad: true);
    if (!await confirm(context, title: 'Remove ${f.name}?', body: 'The file goes for everyone.', yes: 'Remove', danger: true)) return;
    try {
      await api.deleteFile(s.id, '$_base/${f.id}');
      done('File removed.');
    } catch (e) {
      toast('The file was not removed: ${errorText(e)}', bad: true);
    }
  }
}

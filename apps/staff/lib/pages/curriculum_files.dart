// The "Files" tab of curriculum, grade, subject and topic pages: source files (books, past papers,
// syllabuses, marking schemes) that Claude reads through the Eduxal connector to write lessons and
// questions. Same screen as the web dashboard (design/files-api.md).

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import 'content_doc.dart' show levelScopes;
import 'schools_kit.dart';
import 'staff_shared.dart';

/// Categories, by `kind`.
const fileKinds = ['Notes and books', 'Questions and past papers', 'Syllabus', 'Marking schemes', 'Other'];

/// Accepted uploads: extension -> type (the API takes these only).
const _types = {
  'pdf': 'application/pdf',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'mp4': 'video/mp4',
  'webm': 'video/webm',
  'txt': 'text/plain',
  'md': 'text/markdown',
};
const _maxBytes = 100 * 1024 * 1024;

const _fileLevel = {0: 'curriculums', 1: 'grades', 2: 'subjects', 6: 'topics'};

String fileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(bytes < 10 * 1024 * 1024 ? 1 : 0)} MB';
}

class NodeFiles extends StatefulWidget {
  const NodeFiles({super.key, required this.scope, required this.object, required this.path, required this.name, this.onCount});
  final String name;
  final int scope;
  final String object;

  /// The node's ids from the curriculum down (for permission checks).
  final List<String> path;
  final ValueChanged<int>? onCount;
  @override
  State<NodeFiles> createState() => NodeFilesState();
}

class NodeFilesState extends State<NodeFiles> {
  List<Json>? _rows;
  Object? _error;
  String _q = '';
  String _kind = '';

  String get _level => _fileLevel[widget.scope] ?? 'curriculums';
  List<Place> get _chain => [for (final (i, id) in widget.path.indexed) (scope: levelScopes[i], object: id)];

  /// Permissions on a file: on the node it hangs on (an inherited file is checked on its own node).
  List<Place> _chainOf(Json f) {
    if (f.str('object') == widget.object) return _chain;
    final i = widget.path.indexOf(f.str('object'));
    return i < 0 ? const [] : _chain.take(i + 1).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant NodeFiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object != widget.object || oldWidget.scope != widget.scope) {
      setState(() => (_rows = null, _error = null));
      _load();
    }
  }

  Future<void> _load() async {
    final object = widget.object;
    try {
      final rows = await api.nodeFiles(_level, object);
      if (!mounted || object != widget.object) return;
      setState(() => (_rows = rows, _error = null));
      widget.onCount?.call(rows.length);
    } catch (e) {
      if (mounted && object == widget.object) setState(() => _error = e);
    }
  }

  /// Pick a file, then name it and choose its category. Called by the page's + button.
  Future<void> upload() async {
    FilePickerResult? r;
    try {
      r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: _types.keys.toList(), withData: true);
    } catch (e) {
      toast('Could not open the file picker here.', bad: true);
      return;
    }
    final picked = r?.files.single;
    final bytes = picked?.bytes;
    if (picked == null || bytes == null || !mounted) return;
    final ext = (picked.extension ?? picked.name.split('.').last).toLowerCase();
    final mime = _types[ext];
    if (mime == null) {
      toast('Choose a PDF, a photo (JPEG, PNG, WebP), a video (MP4, WebM) or a text file.', bad: true);
      return;
    }
    if (bytes.length > _maxBytes) {
      toast('That file is over 100 MB. Split it or compress it first.', bad: true);
      return;
    }
    final ok = await showSheet<bool>(
      context,
      (c) => _FileSheet(
        title: 'Upload a file',
        intro: 'To ${widget.name} · ${fileSize(bytes.length)}',
        name: picked.name,
        kind: guessKind(picked.name),
        submit: 'Upload',
        problem: bytes.isEmpty ? 'This file is empty.' : null,
        onSubmit: (name, kind) => api.uploadNodeFile(_level, widget.object, Uint8List.fromList(bytes), mime, name: name, kind: kind),
      ),
    );
    if (ok == true) {
      toast('File uploaded');
      _load();
    }
  }

  Future<void> _rename(Json f) async {
    final ok = await showSheet<bool>(
      context,
      (c) => _FileSheet(
        title: 'Edit file',
        name: f.str('name'),
        kind: f.i('kind'),
        submit: 'Save',
        edit: true,
        onSubmit: (name, kind) => api.editFile(f.str('id'), name: name, kind: kind),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _delete(Json f) => confirmAction(
    context,
    title: 'Delete ${f.str('name')}?',
    body: 'Claude will no longer use it for lessons and questions. This cannot be undone.',
    action: 'Delete',
    run: () async {
      await api.deleteFile(f.str('id'));
      toast('File deleted');
      _load();
    },
  );

  /// Downloads the file and opens it in the system viewer; on the web, saves it.
  Future<void> _open(Json f) async {
    try {
      final bytes = await api.fileBytes(f.str('id'));
      final name = f.str('name').replaceAll(RegExp(r'[\\/:*?"<>|]'), '-');
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$name');
        await file.writeAsBytes(bytes, flush: true);
        if (await launchUrl(Uri.file(file.path))) return;
      } catch (_) {}
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the file', fileName: name, bytes: bytes);
      if (path != null) toast('File saved');
    } catch (e) {
      toastError(e);
    }
  }

  String _sub(Json f) {
    final pages = f.n('pages');
    return [
      fileSize(f.i('size')),
      if (pages != null && pages > 0) '$pages page${pages == 1 ? '' : 's'}',
      if (!f.str('type').startsWith('video/'))
        switch (f.i('text')) {
          0 => 'Not read yet',
          2 => 'Scanned, no text',
          3 => 'Could not be read',
          _ => null,
        },
      if (f.str('object') != widget.object && f.str('at').isNotEmpty) 'from ${f.str('at')}',
      [f.s('staff_name'), ago(f.n('created'))].whereType<String>().where((x) => x.isNotEmpty).join(', '),
    ].whereType<String>().where((x) => x.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: _load);
    final rows = _rows;
    final q = _q.toLowerCase();
    final shown = rows?.where((f) => (_kind.isEmpty || '${f.i('kind')}' == _kind) && (q.isEmpty || f.str('name').toLowerCase().contains(q))).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterBar(
          children: [
            SearchField(initial: _q, hint: 'Search files', onSearch: (v) => setState(() => _q = v)),
            SelectFilter(
              label: 'Category',
              value: _kind,
              options: [('', 'All categories'), for (final (i, k) in fileKinds.indexed) ('$i', k)],
              onChanged: (v) => setState(() => _kind = v),
            ),
          ],
        ),
        if (shown == null)
          const Skeleton(rows: 3, height: 60)
        else if (shown.isEmpty)
          EmptyState(
            icon: LucideIcons.fileText,
            title: rows!.isEmpty ? 'No files yet' : 'No files match',
            body: rows.isEmpty ? 'Books, past papers, syllabuses and marking schemes uploaded here help Claude write lessons and questions.' : null,
          )
        else
          for (final (k, label) in fileKinds.indexed)
            if (shown.any((f) => f.i('kind') == k)) ...[
              Caps('$label · ${shown.where((f) => f.i('kind') == k).length}'),
              Group(children: [for (final f in shown.where((f) => f.i('kind') == k)) _row(f)]),
            ],
      ],
    );
  }

  Widget _row(Json f) {
    final chain = _chainOf(f);
    final tips = [
      if (session.can('files', 'rename', chain)) Tip(icon: LucideIcons.textCursorInput, label: 'Rename', onPressed: () => _rename(f)),
      if (session.can('files', 'delete', chain)) Tip(icon: LucideIcons.trash2, label: 'Delete', danger: true, onPressed: () => _delete(f)),
    ];
    return LineTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Ex.paper2, borderRadius: BorderRadius.circular(12)),
        child: Icon(_fileIcon(f.str('type')), size: 20, color: Ex.ink),
      ),
      title: Text(f.str('name')),
      subtitle: Text(_sub(f)),
      trailing: tips.isEmpty ? null : MoreTips(tips: tips, small: true),
      onTap: () => _open(f),
    );
  }
}

IconData _fileIcon(String type) => type.startsWith('image/')
    ? LucideIcons.fileImage
    : type.startsWith('video/')
    ? LucideIcons.fileVideoCamera
    : type == 'application/pdf'
    ? LucideIcons.fileText
    : LucideIcons.file;

/// The category a file name suggests (as the web): past paper, exam or question -> questions; syllabus;
/// marking scheme; otherwise notes.
int guessKind(String name) {
  final n = name.toLowerCase();
  if (RegExp(r'past|paper|exam|question').hasMatch(n)) return 1;
  if (n.contains('syllabus')) return 2;
  if (n.contains('mark')) return 3;
  return 0;
}

/// Upload or edit sheet: a name and the category as wrapping chips (the chosen one is ink), as the web.
class _FileSheet extends StatefulWidget {
  const _FileSheet({
    required this.title,
    this.intro,
    required this.name,
    required this.kind,
    required this.submit,
    required this.onSubmit,
    this.edit = false,
    this.problem,
  });
  final String title;
  final String? intro;
  final String name;
  final int kind;
  final String submit;
  final bool edit;

  /// Shown instead of allowing the upload (an empty file).
  final String? problem;
  final Future<Object?> Function(String name, int kind) onSubmit;
  @override
  State<_FileSheet> createState() => _FileSheetState();
}

class _FileSheetState extends State<_FileSheet> with SheetForm {
  late final _name = TextEditingController(text: widget.name);
  late int _kind = widget.kind;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _ready {
    final n = _name.text.trim();
    if (n.isEmpty || widget.problem != null) return false;
    return !widget.edit || n != widget.name || _kind != widget.kind;
  }

  @override
  Widget build(BuildContext context) => FormFrame(
    title: widget.title,
    intro: widget.intro,
    busy: busy,
    error: widget.problem ?? error,
    submit: widget.submit,
    busyText: widget.edit ? 'Saving…' : 'Uploading…',
    dirty: _kind != widget.kind,
    onSubmit: _ready
        ? () => run(() async {
            await widget.onSubmit(_name.text.trim(), _kind);
            if (mounted) Navigator.of(this.context).pop(true);
          })
        : null,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Name'),
          TextField(
            controller: _name,
            maxLength: 200,
            decoration: const InputDecoration(counterText: ''),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Category'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, k) in fileKinds.indexed)
                ChoiceChip(
                  label: Text(k),
                  selected: _kind == i,
                  showCheckmark: false,
                  selectedColor: Ex.ink,
                  labelStyle: Ex.text(size: 14, weight: FontWeight.w500, color: _kind == i ? Ex.white : Ex.ink),
                  onSelected: (_) => setState(() => _kind = i),
                ),
            ],
          ),
        ],
      ),
    ],
  );
}

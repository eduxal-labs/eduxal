// The lesson editor: title, objectives and ordered blocks (heading, text, worked example, note, image, video).
// Images and videos upload as soon as they are picked. Layout shared with the web: design/content-editor-spec.md.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'content_doc.dart';
import 'content_media.dart';
import 'content_widgets.dart';
import 'curriculum_files.dart' show fileSize;

class _Ctl {
  _Ctl(this.b, VoidCallback touch)
    : text = TextEditingController(text: b.text),
      title = TextEditingController(text: b.title),
      caption = TextEditingController(text: b.caption) {
    text.addListener(() {
      b.text = text.text;
      touch();
    });
    title.addListener(() {
      b.title = title.text;
      touch();
    });
    caption.addListener(() {
      b.caption = caption.text;
      touch();
    });
  }
  final ContentBlock b;
  final TextEditingController text, title, caption;
  final key = UniqueKey();
  bool uploading = false;
  void dispose() {
    text.dispose();
    title.dispose();
    caption.dispose();
  }
}

class LessonEditor extends StatefulWidget {
  const LessonEditor({
    super.key,
    required this.lesson,
    required this.initial,
    required this.inReview,
    required this.canSubmit,
    required this.onCancel,
    required this.onSave,
  });
  final String lesson;
  final LessonDoc initial;
  final bool inReview;
  final bool canSubmit;
  final VoidCallback onCancel;
  final Future<void> Function(LessonDoc doc, bool submit) onSave;
  @override
  State<LessonEditor> createState() => _LessonEditorState();
}

class _LessonEditorState extends State<LessonEditor> {
  late final _title = TextEditingController(text: widget.initial.title)..addListener(_touch);
  late final _objectives = TextEditingController(text: widget.initial.objectives.join('\n'))..addListener(_touch);
  late final List<_Ctl> _blocks = [
    for (final b in widget.initial.blocks.isEmpty ? [ContentBlock('text')] : widget.initial.blocks) _Ctl(b.copy(), _touch),
  ];
  late final Map<String, Json> _media = {
    for (final e in widget.initial.media.entries) e.key: {...e.value},
  };
  final _alts = <String, TextEditingController>{};
  bool _preview = false;
  bool _busy = false;
  String _error = '';

  void _touch() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _objectives.dispose();
    for (final b in _blocks) {
      b.dispose();
    }
    for (final a in _alts.values) {
      a.dispose();
    }
    super.dispose();
  }

  TextEditingController _alt(String id) => _alts.putIfAbsent(id, () {
    final c = TextEditingController(text: _media[id]?.s('alt') ?? '');
    c.addListener(() {
      final m = _media[id];
      if (m == null) return;
      if (c.text.trim().isEmpty) {
        m.remove('alt');
      } else {
        m['alt'] = c.text.trim();
      }
      _touch();
    });
    return c;
  });

  LessonDoc get _doc => LessonDoc(title: _title.text, objectives: _objectives.text.split('\n'), blocks: [for (final c in _blocks) c.b], media: _media);

  bool get _unchanged => sameJson(writeLesson(_doc), writeLesson(widget.initial));
  bool get _uploading => _blocks.any((b) => b.uploading);

  Future<void> _go(bool submit) async {
    final problem = lessonProblem(_doc);
    if (problem != null) return setState(() => _error = problem);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.onSave(_doc, submit);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorText(e);
        });
      }
    }
  }

  Future<void> _cancel() async {
    if (_unchanged || await confirmDiscard(context, _title.text.trim().isEmpty ? 'the lesson' : _title.text.trim())) widget.onCancel();
  }

  void _add(String type, [int? at]) => setState(() {
    final c = _Ctl(ContentBlock(type), _touch);
    _blocks.insert(at ?? _blocks.length, c);
    if (type == 'image' || type == 'video') _pick(c);
  });

  void _move(int i, int d) => setState(() {
    final x = _blocks[i];
    _blocks[i] = _blocks[i + d];
    _blocks[i + d] = x;
  });

  /// Picks and uploads the block's file (or a video's cover when [poster]).
  Future<void> _pick(_Ctl c, {bool poster = false}) async {
    setState(() => c.uploading = true);
    try {
      final r = await pickMedia(widget.lesson, video: c.b.type == 'video' && !poster);
      if (r == null || !mounted) return;
      final (id, info) = r;
      setState(() {
        _media[id] = info;
        if (poster) {
          _media[c.b.media!]?['poster'] = id;
        } else {
          final old = c.b.media == null ? null : _media[c.b.media!];
          // A replaced video keeps its cover.
          if (old?['poster'] != null && info['kind'] == 'video') info['poster'] = old!['poster'];
          c.b.media = id;
        }
      });
    } catch (e) {
      toast(errorText(e), bad: true);
    } finally {
      if (mounted) setState(() => c.uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = _busy || _unchanged || _uploading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Edit lesson', style: Ex.heading(size: 19)),
        const SizedBox(height: 4),
        Text(
          'Saving makes a new version. The live version stays live until a new one is approved.'
          '${widget.inReview ? ' This lesson is in review: saving takes it out, and the approvals so far no longer count.' : ''}',
          style: Ex.mutedSmall,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilterTabs<bool>(
            value: _preview,
            options: const [(false, 'Edit', null), (true, 'Preview', null)],
            onChanged: (v) => setState(() => _preview = v),
          ),
        ),
        const SizedBox(height: 12),
        if (_preview)
          MediaScope(
            lesson: widget.lesson,
            child: DocCard(child: LessonView(doc: readLesson(writeLesson(_doc)))),
          )
        else ...[
          TextField(
            controller: _title,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Title', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _objectives,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Learning objectives (one per line)',
              hintText: 'By the end of the lesson, the learner should be able to…',
              alignLabelWithHint: true,
            ),
          ),
          Caps('Content', trailing: _addMenu()),
          for (final (i, c) in _blocks.indexed) KeyedSubtree(key: c.key, child: _block(i, c)),
        ],
        if (_error.isNotEmpty) FormError(_error),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton(onPressed: _busy ? null : _cancel, child: const Text('Cancel')),
            if (widget.canSubmit) OutlinedButton(onPressed: disabled ? null : () => _go(true), child: const Text('Save and submit')),
            FilledButton(onPressed: disabled ? null : () => _go(false), child: Text(_busy ? 'Saving…' : 'Save version')),
          ],
        ),
      ],
    );
  }

  Widget _addMenu([int? at]) => MoreTips(
    icon: LucideIcons.plus,
    label: at == null ? 'Add a block' : 'Add a block below',
    tips: [for (final (type, name, icon) in blockTypes) Tip(icon: icon, label: name, onPressed: () => _add(type, at))],
  );

  Widget _block(int i, _Ctl c) {
    final (_, name, icon) = blockType(c.b.type);
    final b = c.b;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Ex.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: Ex.ink2),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name, style: Ex.text(size: 14, weight: FontWeight.w600)),
              ),
              _addMenu(i + 1),
              MoreTips(
                tips: [
                  if (i > 0) Tip(icon: LucideIcons.arrowUp, label: 'Move up', onPressed: () => _move(i, -1)),
                  if (i < _blocks.length - 1) Tip(icon: LucideIcons.arrowDown, label: 'Move down', onPressed: () => _move(i, 1)),
                  Tip(icon: LucideIcons.trash2, label: 'Remove', danger: true, onPressed: () => setState(() => _blocks.removeAt(i).dispose())),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: switch (b.type) {
                'heading' => [
                  TextField(
                    controller: c.text,
                    maxLength: 200,
                    decoration: const InputDecoration(labelText: 'Heading', counterText: ''),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterTabs<int>(
                      value: b.level,
                      options: const [(1, 'Large', null), (2, 'Medium', null), (3, 'Small', null)],
                      onChanged: (v) => setState(() => b.level = v),
                    ),
                  ),
                ],
                'example' => [
                  TextField(
                    controller: c.title,
                    maxLength: 200,
                    decoration: const InputDecoration(labelText: 'Title (optional)', hintText: 'Worked example', counterText: ''),
                  ),
                  const SizedBox(height: 10),
                  _rich(c.text, 'Working'),
                ],
                'image' || 'video' => _mediaFields(c),
                _ => [_rich(c.text, b.type == 'note' ? 'Note' : 'Text')],
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _rich(TextEditingController c, String label) => TextField(
    controller: c,
    minLines: 4,
    maxLines: 18,
    keyboardType: TextInputType.multiline,
    decoration: InputDecoration(labelText: label, alignLabelWithHint: true, helperText: richHint, helperMaxLines: 2),
  );

  List<Widget> _mediaFields(_Ctl c) {
    final b = c.b, video = b.type == 'video';
    final info = b.media == null ? null : _media[b.media!];
    final poster = info?.s('poster');
    return [
      if (b.media == null)
        _Drop(
          icon: video ? LucideIcons.video : LucideIcons.image,
          text: c.uploading
              ? 'Uploading…'
              : (video ? 'Choose a video (MP4 or WebM, up to 100 MB)' : 'Choose an image (PNG, JPEG, WebP, GIF or SVG, up to 10 MB)'),
          onTap: c.uploading ? null : () => _pick(c),
        )
      else ...[
        MediaScope(
          lesson: widget.lesson,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: video ? MediaVideo(id: b.media!, info: info, media: _media) : MediaImage(id: b.media!, info: info, maxHeight: 320),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                [if (info?.n('size') != null) fileSize(info!.i('size')), if (info?.n('width') != null) '${info!.i('width')} × ${info.i('height')}'].join(' · '),
                style: Ex.mutedSmall,
              ),
            ),
            if (c.uploading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            Tip(icon: LucideIcons.replace, label: video ? 'Replace the video' : 'Replace the image', onPressed: c.uploading ? null : () => _pick(c)),
          ],
        ),
      ],
      if (!video && b.media != null) ...[
        const SizedBox(height: 8),
        TextField(
          controller: _alt(b.media!),
          maxLength: 500,
          decoration: const InputDecoration(labelText: 'Alt text', hintText: 'What the image shows, for screen readers', counterText: ''),
        ),
      ],
      const SizedBox(height: 10),
      TextField(
        controller: c.caption,
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Caption (optional)', counterText: ''),
      ),
      if (video && b.media != null) ...[
        const SizedBox(height: 10),
        Row(
          children: [
            if (poster != null) ...[
              MediaScope(
                lesson: widget.lesson,
                child: SizedBox(
                  width: 96,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: MediaImage(id: poster, info: _media[poster], maxHeight: 60, fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(poster == null ? 'No cover image' : 'Cover image', style: Ex.text(size: 14, color: Ex.muted)),
            ),
            Tip(
              icon: poster == null ? LucideIcons.imagePlus : LucideIcons.replace,
              label: poster == null ? 'Add a cover image' : 'Replace the cover image',
              onPressed: c.uploading ? null : () => _pick(c, poster: true),
            ),
            if (poster != null) Tip(icon: LucideIcons.x, label: 'Remove the cover image', onPressed: () => setState(() => info!.remove('poster'))),
          ],
        ),
      ],
    ];
  }
}

/// The empty state of an image or video block: a dashed area to pick the file.
class _Drop extends StatelessWidget {
  const _Drop({required this.icon, required this.text, this.onTap});
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Ex.paper,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Ex.line3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Ex.muted),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: Ex.text(size: 14, color: Ex.muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

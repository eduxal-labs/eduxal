// The question editor: stem, figures and parts (text, figures, choices or a model answer, marking points with
// accepted alternatives, answer spaces). A question's marks are the sum of its parts, and a part's marks the
// sum of its marking points. Layout shared with the web: design/content-editor-spec.md.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import 'package:eduxal_core/content.dart' as cx;

import 'answer_space.dart' show spaceSummary;
import 'content_doc.dart';
import 'content_media.dart';
import 'content_widgets.dart';

/// Adds a question, or edits one (saving a new version when the content changed). Resolves to its id once saved.
Future<String?> openQuestionEditor(BuildContext context, {required String lesson, Json? question, QuestionDoc? initial, required bool canSubmit}) =>
    openSheet<String>(
      context,
      builder: (_) => MediaScope(
        lesson: lesson,
        child: QuestionEditor(lesson: lesson, question: question, initial: initial, canSubmit: canSubmit),
      ),
    );

/// Edits question content without saving it anywhere (e.g. what a marking-trial candidate sees).
Future<QuestionDoc?> openQuestionDraft(BuildContext context, {required String lesson, required QuestionDoc initial, required String title}) =>
    openSheet<QuestionDoc>(
      context,
      builder: (_) => MediaScope(
        lesson: lesson,
        child: QuestionEditor(lesson: lesson, initial: initial, canSubmit: false, draftTitle: title),
      ),
    );

class QuestionEditor extends StatefulWidget {
  const QuestionEditor({super.key, required this.lesson, this.question, this.initial, required this.canSubmit, this.draftTitle});
  final String lesson;
  final Json? question;
  final QuestionDoc? initial;
  final bool canSubmit;

  /// Set: only edit and hand the content back (no kind, difficulty or saving).
  final String? draftTitle;
  @override
  State<QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<QuestionEditor> {
  late final QuestionDoc _doc =
      widget.initial?.copy() ??
      QuestionDoc(
        parts: [
          Part(options: ['', '', '', '']),
        ],
      );
  late final String _before = _json();
  late int _kind = widget.question?.i('kind') ?? (_doc.parts.first.options != null ? 0 : 1);
  late int _difficulty = widget.question?.n('difficulty') ?? 2;
  bool _preview = false;
  bool _busy = false;
  bool _uploading = false;
  String _error = '';
  bool _duplicate = false;

  bool get _draft => widget.draftTitle != null;
  String _json() => writeQuestion(_doc).toString();
  bool get _changed => _json() != _before || _kind != (widget.question?.i('kind') ?? _kind) || _difficulty != (widget.question?.n('difficulty') ?? _difficulty);

  void _set(VoidCallback f) => setState(f);

  void _setKind(int k) => setState(() {
    _kind = k;
    // Multiple choice: a single part without choices gets them.
    if (k == 0 && _doc.parts.length == 1) _doc.parts.first.options ??= ['', '', '', ''];
  });

  Future<void> _close() async {
    if (!_changed || await confirmDiscard(context, _draft ? widget.draftTitle! : 'the question')) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _save(bool submit) async {
    setState(() {
      _error = '';
      _duplicate = false;
    });
    final problem = questionProblem(_doc);
    if (problem != null) return setState(() => _error = problem);
    if (_draft) return Navigator.of(context).pop(_doc);
    final content = writeQuestion(_doc);
    setState(() => _busy = true);
    try {
      final q = widget.question;
      String id;
      String? version;
      if (q == null) {
        final r = await api.createQuestion(widget.lesson, {'kind': _kind, 'difficulty': _difficulty, 'content': content});
        id = r.str('id');
        version = r.s('version');
      } else {
        id = q.str('id');
        if (q.i('kind') != _kind || q.i('difficulty') != _difficulty) await api.updateQuestion(id, {'kind': _kind, 'difficulty': _difficulty});
        if (_json() != _before || widget.initial == null) version = (await api.saveVersion('questions', id, content)).s('version');
      }
      if (submit) await api.submit('questions', id, version);
      toast(q != null ? (version != null ? 'Saved as a new version' : 'Saved') : 'Question added');
      if (submit) toast('Sent for review');
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e is ApiError && e.code == 'duplicate') {
          _duplicate = true;
          _error = 'This lesson already has a question with the same wording. Change the wording, or edit the one that exists.';
        } else {
          _error = errorText(e);
        }
      });
    }
  }

  Future<void> _addFigure(List<String> to) async {
    setState(() => _uploading = true);
    try {
      final r = await pickMedia(widget.lesson, video: false);
      if (r != null && mounted) {
        setState(() {
          _doc.media[r.$1] = r.$2;
          to.add(r.$1);
        });
      }
    } catch (e) {
      toast(errorText(e), bad: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _addPart() => setState(() {
    if (_doc.parts.length == 1 && _doc.parts.first.label.isEmpty) _doc.parts.first.label = 'a';
    _doc.parts.add(Part(label: nextLabel(_doc.parts), options: _kind == 0 ? ['', '', '', ''] : null));
  });

  void _removePart(int i) => setState(() {
    _doc.parts.removeAt(i);
    if (_doc.parts.length == 1 && _doc.parts.first.label == 'a') _doc.parts.first.label = '';
  });

  @override
  Widget build(BuildContext context) {
    final editing = widget.question != null;
    final title = widget.draftTitle ?? (editing ? 'Edit question' : 'Add a question');
    final many = _doc.parts.length > 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy) _close();
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHead(title, onClose: _busy ? null : _close),
            if (editing)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Saving makes a new version for review. The live version stays until a new one is approved.',
                  style: Ex.text(size: 14, color: Ex.muted),
                ),
              ),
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
              DocCard(child: QuestionView(doc: readQuestion(writeQuestion(_doc))))
            else ...[
              if (!_draft) ...[
                DropdownButtonFormField<int>(
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kind'),
                  items: [
                    for (final k in [0, 1, 2, 3, 4]) DropdownMenuItem(value: k, child: Text(questionKind[k]!.$1)),
                  ],
                  onChanged: (k) => k == null ? null : _setKind(k),
                ),
                const SizedBox(height: 14),
                Text('Difficulty', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                FilterTabs<int>(value: _difficulty, options: [for (var d = 1; d <= 5; d++) (d, '$d', null)], onChanged: (d) => setState(() => _difficulty = d)),
                Text('1 is easiest, 5 hardest.', style: Ex.text(size: 12.5, color: Ex.muted)),
                const SizedBox(height: 14),
              ],
              TextFormField(
                initialValue: _doc.stem,
                minLines: 3,
                maxLines: 10,
                onChanged: (v) => _set(() {
                  _doc.stem = v;
                  _duplicate = false;
                }),
                decoration: InputDecoration(
                  labelText: 'Question',
                  alignLabelWithHint: true,
                  helperText: richHint,
                  errorText: _duplicate ? 'Same wording as another question' : null,
                ),
              ),
              _Figures(ids: _doc.figures, media: _doc.media, busy: _uploading, onAdd: () => _addFigure(_doc.figures), onChanged: () => setState(() {})),
              Caps(
                'Parts',
                trailing: Tip(icon: LucideIcons.plus, label: 'Add a part', onPressed: _doc.parts.length >= 26 ? null : _addPart),
              ),
              for (final (i, p) in _doc.parts.indexed)
                _PartEditor(
                  key: ObjectKey(p),
                  part: p,
                  many: many,
                  media: _doc.media,
                  uploading: _uploading,
                  onChanged: () => setState(() {}),
                  onAddFigure: () => _addFigure(p.figures),
                  onRemove: many ? () => _removePart(i) : null,
                  onMove: many
                      ? (d) => setState(() {
                          final x = _doc.parts[i];
                          _doc.parts[i] = _doc.parts[i + d];
                          _doc.parts[i + d] = x;
                        })
                      : null,
                  first: i == 0,
                  last: i == _doc.parts.length - 1,
                ),
            ],
            if (!_preview)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Total: ${marksText(_doc.marks)}',
                  style: Ex.text(size: 14, weight: FontWeight.w700, color: Ex.ink2),
                ),
              ),
            if (_error.isNotEmpty) FormError(_error),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(onPressed: _busy ? null : _close, child: const Text('Cancel')),
                if (widget.canSubmit && !_draft)
                  OutlinedButton(onPressed: _busy || _uploading ? null : () => _save(true), child: const Text('Save and submit')),
                FilledButton(
                  onPressed: _busy || _uploading ? null : () => _save(false),
                  child: Text(
                    _busy
                        ? 'Saving…'
                        : _draft
                        ? 'Done'
                        : editing
                        ? 'Save'
                        : 'Add question',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Thumbnails of figures with a remove button each, and + to add one.
class _Figures extends StatelessWidget {
  const _Figures({required this.ids, required this.media, required this.busy, required this.onAdd, required this.onChanged});
  final List<String> ids;
  final Map<String, Json> media;
  final bool busy;
  final VoidCallback onAdd;
  final VoidCallback onChanged;
  final String label = 'Figures';
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ids.isEmpty ? '$label (images, optional)' : label,
                style: Ex.text(size: 13.5, weight: FontWeight.w600, color: Ex.muted),
              ),
            ),
            if (busy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            Tip(icon: LucideIcons.imagePlus, label: 'Add an image', onPressed: busy || ids.length >= 10 ? null : onAdd),
          ],
        ),
        if (ids.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in ids)
                SizedBox(
                  width: 120,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: MediaImage(id: id, info: media[id], maxHeight: 90, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: Tip(
                            icon: LucideIcons.x,
                            label: 'Remove the image',
                            size: 16,
                            onPressed: () {
                              ids.remove(id);
                              onChanged();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _PartEditor extends StatelessWidget {
  const _PartEditor({
    super.key,
    required this.part,
    required this.many,
    required this.media,
    required this.uploading,
    required this.onChanged,
    required this.onAddFigure,
    required this.first,
    required this.last,
    this.onRemove,
    this.onMove,
  });
  final Part part;
  final bool many;
  final Map<String, Json> media;
  final bool uploading;
  final VoidCallback onChanged;
  final VoidCallback onAddFigure;
  final VoidCallback? onRemove;
  final void Function(int)? onMove;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = part;
    void set(VoidCallback f) {
      f();
      onChanged();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 14),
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
              if (many) ...[
                SizedBox(
                  width: 74,
                  child: TextFormField(
                    initialValue: p.label,
                    maxLength: 4,
                    onChanged: (v) => set(() => p.label = v.trim()),
                    decoration: const InputDecoration(labelText: 'Label', counterText: '', isDense: true),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text('${many ? 'Part' : 'Answer and marking'} · ${marksText(p.marks)}', style: Ex.text(size: 14, weight: FontWeight.w600)),
              ),
              if (many)
                MoreTips(
                  tips: [
                    if (!first) Tip(icon: LucideIcons.arrowUp, label: 'Move up', onPressed: () => onMove!(-1)),
                    if (!last) Tip(icon: LucideIcons.arrowDown, label: 'Move down', onPressed: () => onMove!(1)),
                    Tip(icon: LucideIcons.trash2, label: 'Remove the part', danger: true, onPressed: onRemove),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: p.text,
            minLines: many ? 2 : 1,
            maxLines: 8,
            onChanged: (v) => set(() => p.text = v),
            decoration: InputDecoration(
              labelText: many ? 'Part text' : 'Instruction under the question (optional)',
              alignLabelWithHint: true,
              helperText: richHint,
            ),
          ),
          _Figures(ids: p.figures, media: media, busy: uploading, onAdd: onAddFigure, onChanged: onChanged),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: p.options != null,
            title: Text('Choices', style: Ex.text(size: 14.5, weight: FontWeight.w600)),
            subtitle: Text(p.options != null ? 'Learners pick one option' : 'Learners write the answer', style: Ex.mutedSmall),
            onChanged: (on) => set(() {
              p.options = on ? (p.options ?? ['', '', '', '']) : null;
              p.correct = on ? p.correct : null;
              // The default spaces follow: 4 lines <-> bubbles.
              final only = p.space.length == 1 ? p.space.first : null;
              if (on && only != null && only['kind'] == 'lines' && only['lines'] == 4) p.space = [newSpace('choice')];
              if (!on && only != null && only['kind'] == 'choice') p.space = [newSpace('lines')];
              p.space.removeWhere((s) => s['kind'] == 'choice' && !on);
            }),
          ),
          if (p.options != null)
            _options(p, set)
          else ...[
            TextFormField(
              initialValue: p.answer,
              minLines: 2,
              maxLines: 8,
              onChanged: (v) => set(() => p.answer = v),
              decoration: const InputDecoration(labelText: 'Model answer (optional)', alignLabelWithHint: true, helperText: richHint),
            ),
          ],
          Caps(
            'Marking points',
            trailing: Tip(
              icon: LucideIcons.plus,
              label: 'Add a marking point',
              onPressed: p.rubric.length >= 50 ? null : () => set(() => p.rubric.add(Rubric())),
            ),
          ),
          for (final (j, r) in p.rubric.indexed) _point(p, j, r, set),
          Caps(
            'Answer space',
            trailing: Tip(
              icon: LucideIcons.plus,
              label: 'Add an answer space',
              onPressed: p.space.length >= 6 ? null : () => set(() => p.space.add(newSpace(p.space.isEmpty && p.options == null ? 'lines' : 'answer'))),
            ),
          ),
          if (p.space.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 4),
              child: Text(p.options != null ? 'Default: bubbles beside the options.' : 'Default: 4 lines.', style: Ex.mutedSmall),
            ),
          for (final (j, s) in p.space.indexed)
            _SpaceEditor(
              key: ObjectKey(s),
              space: s,
              hasOptions: p.options != null,
              onChanged: onChanged,
              onKind: (k) => set(() => p.space[j] = newSpace(k)),
              onRemove: () => set(() => p.space.removeAt(j)),
            ),
        ],
      ),
    );
  }

  Widget _options(Part p, void Function(VoidCallback) set) => RadioGroup<int>(
    groupValue: p.correct,
    onChanged: (v) => set(() => p.correct = v),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Options (pick the right one)', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
        for (final (i, o) in p.options!.indexed)
          Padding(
            key: ValueKey('o${p.options!.length}-$i'),
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Tooltip(
                  message: 'Option ${letter(i)} is right',
                  child: Radio<int>(value: i),
                ),
                SizedBox(
                  width: 20,
                  child: Text(letter(i), style: Ex.text(weight: FontWeight.w700)),
                ),
                Expanded(
                  child: TextFormField(
                    initialValue: o,
                    onChanged: (v) => set(() => p.options![i] = v),
                    decoration: InputDecoration(hintText: 'Option ${letter(i)}', isDense: true),
                  ),
                ),
                Tip(
                  icon: LucideIcons.x,
                  label: 'Remove option',
                  size: 16,
                  onPressed: p.options!.length <= 2
                      ? null
                      : () => set(() {
                          p.options!.removeAt(i);
                          final cur = p.correct;
                          p.correct = cur == null || cur == i ? null : (cur > i ? cur - 1 : cur);
                        }),
                ),
              ],
            ),
          ),
        if (p.options!.length < 8)
          TextButton.icon(onPressed: () => set(() => p.options!.add('')), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Add an option')),
      ],
    ),
  );

  Widget _point(Part p, int j, Rubric r, void Function(VoidCallback) set) => Container(
    key: ObjectKey(r),
    margin: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 70,
              child: TextFormField(
                initialValue: '${r.marks}',
                keyboardType: TextInputType.number,
                onChanged: (v) => set(() => r.marks = int.tryParse(v.trim()) ?? 0),
                decoration: const InputDecoration(labelText: 'Marks', isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: r.point,
                minLines: 1,
                maxLines: 5,
                onChanged: (v) => set(() => r.point = v),
                decoration: const InputDecoration(labelText: 'What earns the marks', isDense: true),
              ),
            ),
            Tip(
              icon: LucideIcons.x,
              label: 'Remove the marking point',
              size: 16,
              onPressed: p.rubric.length <= 1 ? null : () => set(() => p.rubric.removeAt(j)),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 80, right: 34, top: 6),
          child: TextFormField(
            initialValue: r.accept.join('\n'),
            minLines: 1,
            maxLines: 5,
            onChanged: (v) => set(() => r.accept = v.split('\n')),
            decoration: const InputDecoration(labelText: 'Also accept (one per line, optional)', isDense: true),
          ),
        ),
      ],
    ),
  );
}

/// One answer space: its kind and that kind's settings.
class _SpaceEditor extends StatelessWidget {
  const _SpaceEditor({super.key, required this.space, required this.hasOptions, required this.onChanged, required this.onKind, required this.onRemove});
  final Json space;
  final bool hasOptions;
  final VoidCallback onChanged;
  final ValueChanged<String> onKind;
  final VoidCallback onRemove;

  void _put(String k, Object? v) {
    if (v == null || v == '') {
      space.remove(k);
    } else {
      space[k] = v;
    }
    onChanged();
  }

  Widget _int(String key, String label, {bool optional = false}) => SizedBox(
    width: 116,
    child: TextFormField(
      initialValue: space[key] == null ? '' : '${space[key]}',
      keyboardType: TextInputType.number,
      onChanged: (v) => _put(key, int.tryParse(v.trim()) ?? (optional ? null : 0)),
      decoration: InputDecoration(labelText: label, isDense: true),
    ),
  );

  Widget _numIn(Json into, String key, String label, {VoidCallback? after}) => SizedBox(
    width: 96,
    child: TextFormField(
      initialValue: into[key] == null ? '' : '${into[key]}',
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      onChanged: (v) {
        final n = num.tryParse(v.trim());
        if (n == null) {
          into.remove(key);
        } else {
          into[key] = n == n.roundToDouble() ? n.toInt() : n;
        }
        after?.call();
        onChanged();
      },
      decoration: InputDecoration(labelText: label, isDense: true),
    ),
  );

  Widget _text(String key, String label, {double width = 160}) => SizedBox(
    width: width,
    child: TextFormField(
      initialValue: space.s(key) ?? '',
      onChanged: (v) => _put(key, v),
      decoration: InputDecoration(labelText: label, isDense: true),
    ),
  );

  Widget _choose(String key, String label, List<(String, String)> values, {String? fallback}) => SizedBox(
    width: 150,
    child: DropdownButtonFormField<String>(
      initialValue: space.s(key) ?? fallback,
      isDense: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [for (final (v, l) in values) DropdownMenuItem(value: v, child: Text(l))],
      onChanged: (v) => _put(key, v == fallback ? null : v),
    ),
  );

  Widget _axis(String key, String name) {
    final a = space.obj(key);
    if (a == null) {
      return TextButton.icon(
        onPressed: () => _put(key, <String, dynamic>{'min': 0, 'max': 10, 'step': 1}),
        icon: const Icon(LucideIcons.plus, size: 16),
        label: Text('Add the $name axis'),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 54,
          child: Text('$name axis', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
        ),
        _numIn(a, 'min', 'From'),
        _numIn(a, 'max', 'To'),
        _numIn(a, 'step', 'Step'),
        SizedBox(
          width: 120,
          child: TextFormField(
            initialValue: a.s('label') ?? '',
            onChanged: (v) {
              if (v.trim().isEmpty) {
                a.remove('label');
              } else {
                a['label'] = v.trim();
              }
              onChanged();
            },
            decoration: const InputDecoration(labelText: 'Label', isDense: true),
          ),
        ),
        Tip(icon: LucideIcons.x, label: 'Remove the $name axis', size: 16, onPressed: () => _put(key, null)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = space.s('kind') ?? 'lines';
    final settings = <Widget>[
      ...switch (kind) {
        'lines' => [_int('lines', 'Lines (1-40)')],
        'answer' => [
          _text('before', 'Before, e.g. x ='),
          _text('after', 'After, e.g. cm', width: 120),
          _choose('width', 'Line', const [('short', 'Short'), ('half', 'Half width'), ('full', 'Full width')], fallback: 'short'),
        ],
        'digits' => [
          _int('count', 'Boxes (1-20)'),
          _int('decimal', 'Before the point', optional: true),
          SizedBox(
            width: 170,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: space['sign'] == true,
              onChanged: (v) => _put('sign', v == true ? true : null),
              title: const Text('Sign box (+/−)'),
            ),
          ),
        ],
        'grid' => [_int('rows', 'Rows (1-50)'), _int('cols', 'Columns (1-36)', optional: true)],
        'graph' => [_numIn(space, 'width', 'Width cm'), _numIn(space, 'height', 'Height cm')],
        'box' => [
          _int('height', 'Height in lines'),
          _choose('width', 'Width', const [('full', 'Full width'), ('half', 'Half width')], fallback: 'full'),
        ],
        'table' => [
          SizedBox(
            width: 260,
            child: TextFormField(
              initialValue: [for (final c in (space['columns'] as List? ?? const [])) '$c'].join(' | '),
              onChanged: (v) {
                final cols = v.split('|').map((c) => c.trim()).toList();
                space['columns'] = cols;
                // Pre-filled cells must match the number of columns: drop them when columns change.
                space.remove('cells');
                onChanged();
              },
              decoration: const InputDecoration(labelText: 'Column headings, split by |', hintText: 'x | y', isDense: true),
            ),
          ),
          _int('rows', 'Rows (1-30)'),
        ],
        'numberline' => [_numIn(space, 'min', 'From'), _numIn(space, 'max', 'To'), _numIn(space, 'step', 'Step')],
        _ => const <Widget>[],
      },
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
      decoration: BoxDecoration(color: Ex.paper, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kind of space', isDense: true),
                  items: [
                    for (final (k, name, icon) in spaceKinds)
                      if (k != 'choice' || hasOptions)
                        DropdownMenuItem(
                          value: k,
                          child: Row(
                            children: [
                              Icon(icon, size: 16, color: Ex.ink2),
                              const SizedBox(width: 8),
                              Text(name),
                            ],
                          ),
                        ),
                  ],
                  onChanged: (k) => k == null || k == kind ? null : onKind(k),
                ),
              ),
              Tip(icon: LucideIcons.x, label: 'Remove the answer space', size: 16, onPressed: onRemove),
            ],
          ),
          if (settings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: settings),
          ],
          if (kind == 'graph') ...[const SizedBox(height: 8), _axis('x', 'x'), const SizedBox(height: 6), _axis('y', 'y')],
          if (kind != 'choice' && kind != 'none') ...[
            const SizedBox(height: 10),
            Text(spaceSummary(space), style: Ex.mutedSmall),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(10)),
              child: cx.SpaceView(space: cx.Space.of(space)),
            ),
          ],
        ],
      ),
    );
  }
}

// Writing the school's own question with a rubric. A teacher of the subject (and heads and owners) taps Add on a lesson or on a
// topic's Questions tab, writes the stem (formulas between $…$ as in lessons), the parts with marks, options, model answer, marking
// points that must add up to the part's marks, other answers to accept, common mistakes, pictures and answer spaces, and looks at
// it exactly as a student will see it (Preview, with and without the answer). Save queues `own_questions.add` (or `edit`, a new
// version) through the normal sync, so it works offline; the body is kept on the device at once (own_questions.dart).

import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'own_questions.dart';
import 'store.dart';

/// A picture chosen on the device.
typedef PickedPicture = ({Uint8List bytes, String type, String name});

/// How a picture is chosen and sent to the school; tests replace them.
Future<PickedPicture?> Function() pickPicture = _pickPicture;
Future<void> Function(String school, String id, Uint8List bytes, String type) putPicture = (school, id, bytes, type) => api.putFile(school, 'own/$id', bytes, type);

Future<PickedPicture?> _pickPicture() async {
  final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif'], withData: true);
  final f = r?.files.firstOrNull;
  if (f == null || f.bytes == null) return null;
  final ext = (f.extension ?? '').toLowerCase();
  return (bytes: f.bytes!, type: ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : ext == 'gif' ? 'image/gif' : 'image/jpeg', name: f.name);
}

/// Opens the editor: [existing] to change a question (a new version is saved), else a new one in [topic].
Future<void> openQuestionEditor(BuildContext context, {required ContentStore store, String? topic, String? lesson, Published? existing}) =>
    go<void>(context, QuestionEditorPage(store: store, topic: topic, lesson: lesson, existing: existing));

class QuestionEditorPage extends StatefulWidget {
  const QuestionEditorPage({super.key, required this.store, this.topic, this.lesson, this.existing});
  final ContentStore store;

  /// The topic whose lessons the question can go in (when no [lesson] is given).
  final String? topic;
  final String? lesson;
  final Published? existing;
  @override
  State<QuestionEditorPage> createState() => _QuestionEditorPageState();
}

class _QuestionEditorPageState extends State<QuestionEditorPage> {
  OwnDraft _d = OwnDraft();
  bool _loading = true;
  String _tab = 'write';
  String? _lesson;
  List<(String, String)> _lessons = [];
  bool _tried = false;
  bool _busy = false;
  final _bytes = <String, Uint8List>{};
  final _sent = <String>{};
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading || _lessons.isNotEmpty) return;
    final s = School.of(context);
    final topic = widget.topic ?? topicOfLesson(s, widget.lesson ?? widget.existing?.lesson);
    _lessons = topic == null
        ? []
        : [for (final l in s.db.select('SELECT id, name FROM lessons WHERE topic = ? AND content IS NOT NULL ORDER BY position', [bytesOf(topic)])) (hexOf(l['id']), (l['name'] as String?) ?? '')];
    _lesson = widget.existing?.lesson ?? widget.lesson ?? _lessons.firstOrNull?.$1;
    final e = widget.existing;
    if (e == null) {
      _loading = false;
    } else {
      widget.store.questionJson(e.id, e.version).then((j) {
        if (!mounted) return;
        setState(() {
          _d = OwnDraft.of(j, kind: e.kind, difficulty: e.difficulty.clamp(1, 5));
          for (final p in _d.pictures.keys) {
            _sent.add(p);
          }
          _loading = false;
        });
      }).catchError((Object _) {
        if (mounted) setState(() => (_loading = false, _loadError = 'This question is not on this device yet. Connect to the internet to change it.'));
      });
    }
  }

  void _touch(VoidCallback f) => setState(f);

  Future<void> _save() async {
    final s = School.of(context);
    setState(() => _tried = true);
    if (_lesson == null) {
      toast('There is no lesson to put the question in.', bad: true);
      return;
    }
    if (_d.problems().isNotEmpty) return;
    if (_d.pictures.keys.any((p) => !_sent.contains(p))) {
      toast('A picture has not reached the school yet. Connect to the internet and try again.', bad: true);
      return;
    }
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final e = widget.existing;
    if (e == null) {
      await addOwn(s, widget.store, lesson: _lesson!, draft: _d);
    } else {
      await editOwn(s, widget.store, id: e.id, draft: _d);
    }
    done(e == null ? 'Question saved.' : 'Question changed.', offline: !s.sync.online);
    nav.pop();
  }

  Future<void> _picture() async {
    final s = School.of(context);
    final pic = await pickPicture();
    if (pic == null || !mounted) return;
    if (pic.bytes.length > 5 * 1024 * 1024) {
      toast('Pictures can be up to 5 MB.', bad: true);
      return;
    }
    final id = newMediaId();
    setState(() {
      _d.pictures[id] = DraftPicture(id, pic.type, '');
      _d.figures.add(id);
      _bytes[id] = pic.bytes;
    });
    await widget.store.keepMedia(id, pic.bytes);
    try {
      await putPicture(s.id, id, pic.bytes, pic.type);
      _sent.add(id);
    } catch (_) {
      if (mounted) toast('The picture could not be sent. Pictures need the internet: connect and add it again.', bad: true);
      if (mounted) {
        setState(() {
          _d.pictures.remove(id);
          _d.figures.remove(id);
        });
      }
    }
  }

  InputDecoration _box([String? hint]) => InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Ex.white,
    hintText: hint,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5D2C8))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5D2C8))),
  );

  Widget _label(String t, {String? hint}) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kBody)),
        if (hint != null) Text(hint, style: Ex.text(size: 12.5, color: kMuted)),
      ],
    ),
  );

  Widget _card(List<Widget> children, {Key? key}) => Container(
    key: key,
    constraints: const BoxConstraints(maxWidth: 760),
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final problems = _tried ? _d.problems() : const <String>[];
    return DrillPage(
      title: editing ? 'Edit question' : 'Add question',
      subtitle: 'The school\'s own question with a rubric',
      action: _busy ? null : 'Save',
      onAction: _save,
      children: [
        const SizedBox(height: 8),
        Segments<String>(items: const [('write', 'Write'), ('preview', 'Preview')], value: _tab, onChanged: (v) => setState(() => _tab = v)),
        if (_loadError != null)
          Padding(padding: const EdgeInsets.only(top: 14), child: Note(_loadError!, tint: Tint.amber))
        else if (_loading)
          const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)))
        else if (_tab == 'preview')
          _preview()
        else ...[
          ..._basics(),
          ..._stem(),
          for (final (i, p) in _d.parts.indexed) _part(i, p),
          if (_d.parts.length < maxParts)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  key: const Key('addPart'),
                  onPressed: () => _touch(() => _d.parts.add(DraftPart(label: _nextLabel(), options: _d.kind == 0 ? ['', ''] : null))),
                  child: const Text('Add'),
                ),
              ),
            ),
          if (problems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                key: const Key('problems'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final p in problems.take(6)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Note(p, tint: Tint.red)),
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }

  String _nextLabel() {
    const abc = 'abcdefghijklmnopqrstuvwxyz';
    final used = {for (final p in _d.parts) p.label};
    return [for (var i = 0; i < abc.length; i++) abc[i]].firstWhere((l) => !used.contains(l), orElse: () => '');
  }

  List<Widget> _basics() => [
    _card([
      _label('Kind'),
      DropdownButtonFormField<int>(
        key: ValueKey('kind:${_d.kind}'),
        initialValue: _d.kind,
        isExpanded: true,
        decoration: _box(),
        items: [for (final (i, k) in questionKinds.indexed) DropdownMenuItem(value: i, child: Text(k))],
        onChanged: (v) => _touch(() {
          _d.kind = v ?? 2;
          if (_d.kind == 0) {
            for (final p in _d.parts) {
              if (p.options.isEmpty) p.options = ['', ''];
            }
          }
        }),
      ),
      if (_lessons.length > 1 && widget.existing == null) ...[
        _label('Lesson'),
        DropdownButtonFormField<String>(
          key: const Key('lesson'),
          initialValue: _lesson,
          isExpanded: true,
          decoration: _box(),
          items: [for (final l in _lessons) DropdownMenuItem(value: l.$1, child: Text(l.$2, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => _touch(() => _lesson = v),
        ),
      ],
      _label('Difficulty', hint: '1 is easy, 5 is hard'),
      Wrap(
        spacing: 8,
        children: [
          for (var i = 1; i <= 5; i++)
            ChoiceChip(
              key: Key('difficulty:$i'),
              label: Text('$i'),
              selected: _d.difficulty == i,
              selectedColor: Ex.ink,
              showCheckmark: false,
              labelStyle: Ex.text(size: 13.5, weight: FontWeight.w600, color: _d.difficulty == i ? Ex.white : kBody),
              onSelected: (_) => _touch(() => _d.difficulty = i),
            ),
        ],
      ),
    ]),
  ];

  List<Widget> _stem() => [
    _card([
      _label('Question', hint: 'Put formulas between dollar signs, like \$\\frac{1}{2}\$. **bold** and *italic* work.'),
      TextFormField(key: const Key('stem'), initialValue: _d.stem, minLines: 3, maxLines: 10, decoration: _box('Write the question'), onChanged: (v) => _d.stem = v),
      for (final id in _d.figures)
        if (_d.pictures[id] != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_bytes[id] != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(_bytes[id]!, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 64, height: 64))),
                const SizedBox(width: 10),
                Expanded(child: TextFormField(key: Key('alt:$id'), initialValue: _d.pictures[id]!.alt, decoration: _box('What the picture shows'), onChanged: (v) => _d.pictures[id]!.alt = v)),
                TextButton(
                  onPressed: () => _touch(() {
                    _d.figures.remove(id);
                    _d.pictures.remove(id);
                    for (final p in _d.parts) {
                      p.figures.remove(id);
                    }
                  }),
                  child: const Text('Remove'),
                ),
              ],
            ),
          ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Align(alignment: Alignment.centerLeft, child: OutlinedButton(key: const Key('picture'), onPressed: _picture, child: const Text('Picture'))),
      ),
    ]),
  ];

  Widget _part(int i, DraftPart p) {
    final multi = _d.parts.length > 1;
    return _card(key: ObjectKey(p), [
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(
          children: [
            Expanded(child: Text(multi ? 'Part ${p.label.isEmpty ? i + 1 : p.label}' : 'Answer and marks', style: Ex.heading(size: 15))),
            if (multi) TextButton(key: Key('removePart:$i'), onPressed: () => _touch(() => _d.parts.remove(p)), child: const Text('Remove')),
          ],
        ),
      ),
      if (multi) ...[
        _label('Label', hint: 'a, b, c … or i, ii'),
        SizedBox(width: 120, child: TextFormField(key: Key('label:$i'), initialValue: p.label, decoration: _box('a'), onChanged: (v) => p.label = v)),
      ],
      _label(multi ? 'What this part asks' : 'More to ask (optional)'),
      TextFormField(key: Key('text:$i'), initialValue: p.text, minLines: 1, maxLines: 6, decoration: _box(), onChanged: (v) => p.text = v),
      _label('Marks'),
      SizedBox(
        width: 120,
        child: TextFormField(
          key: Key('marks:$i'),
          initialValue: '${p.marks}',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _box(),
          onChanged: (v) => _touch(() => p.marks = int.tryParse(v) ?? 0),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Expanded(child: Text('Choose from options', style: Ex.text(size: 14.5, weight: FontWeight.w600))),
            Switch(
              key: Key('choices:$i'),
              value: p.isChoice,
              onChanged: (v) => _touch(() {
                p.options = v ? ['', ''] : [];
                p.answerIndex = null;
              }),
            ),
          ],
        ),
      ),
      if (p.isChoice) ...[
        for (final (j, o) in p.options.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Radio<int>(key: Key('correct:$i:$j'), value: j, groupValue: p.answerIndex, onChanged: (v) => _touch(() => p.answerIndex = v)),
                Expanded(child: TextFormField(key: Key('option:$i:$j:${p.options.length}'), initialValue: o, decoration: _box('Option ${letter(j)}'), onChanged: (v) => p.options[j] = v)),
                if (p.options.length > 2)
                  TextButton(
                    onPressed: () => _touch(() {
                      p.options.removeAt(j);
                      if (p.answerIndex == j) p.answerIndex = null;
                      if (p.answerIndex != null && p.answerIndex! > j) p.answerIndex = p.answerIndex! - 1;
                    }),
                    child: const Text('Remove'),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Tap the circle beside the correct option.', style: Ex.text(size: 12.5, color: kMuted)),
        ),
        if (p.options.length < maxOptions)
          Align(alignment: Alignment.centerLeft, child: TextButton(key: Key('addOption:$i'), onPressed: () => _touch(() => p.options.add('')), child: const Text('Add'))),
      ] else ...[
        _label('Model answer'),
        TextFormField(key: Key('answer:$i'), initialValue: p.answer, minLines: 1, maxLines: 6, decoration: _box(), onChanged: (v) => p.answer = v),
      ],
      _label('Marking points', hint: p.isChoice ? 'Optional: the right option is worth all the marks when you add none.' : 'Each point earns marks. They must add up to the part\'s marks.'),
      for (final (j, r) in p.rubric.indexed) _point(i, j, p, r),
      Align(alignment: Alignment.centerLeft, child: TextButton(key: Key('addPoint:$i'), onPressed: () => _touch(() => p.rubric.add(DraftPoint(marks: 1))), child: const Text('Add'))),
      if (p.rubric.isNotEmpty || !p.isChoice)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            p.totalWords,
            key: Key('total:$i'),
            style: Ex.text(size: 13.5, weight: FontWeight.w600, color: p.pointsAdd && p.rubric.isNotEmpty ? Tint.teal.fg : Ex.redInk),
          ),
        ),
      _label('Common mistakes', hint: 'Answers that look right but earn no marks. Marking is told to give them nothing.'),
      for (final (j, m) in p.mistakes.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: TextFormField(key: Key('mistake:$i:$j:${p.mistakes.length}'), initialValue: m, decoration: _box(), onChanged: (v) => p.mistakes[j] = v)),
              TextButton(onPressed: () => _touch(() => p.mistakes.removeAt(j)), child: const Text('Remove')),
            ],
          ),
        ),
      Align(alignment: Alignment.centerLeft, child: TextButton(key: Key('addMistake:$i'), onPressed: () => _touch(() => p.mistakes.add('')), child: const Text('Add'))),
      if (!p.isChoice) ...[_label('Space to write', hint: 'What students get under the question. Four lines when you pick nothing.'), _spaces(i, p)],
    ]);
  }

  Widget _point(int i, int j, DraftPart p, DraftPoint r) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: TextFormField(
                  key: Key('pmarks:$i:$j:${p.rubric.length}'),
                  initialValue: '${r.marks}',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _box('Marks'),
                  onChanged: (v) => _touch(() => r.marks = int.tryParse(v) ?? 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(key: Key('point:$i:$j:${p.rubric.length}'), initialValue: r.point, minLines: 1, maxLines: 4, decoration: _box('What earns the marks'), onChanged: (v) => r.point = v)),
              TextButton(onPressed: () => _touch(() => p.rubric.removeAt(j)), child: const Text('Remove')),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: Key('accept:$i:$j:${p.rubric.length}'),
            initialValue: r.accept.join('; '),
            decoration: _box('Other answers to accept, separated by ;'),
            onChanged: (v) => r.accept = [for (final a in v.split(';')) if (a.trim().isNotEmpty) a.trim()],
          ),
        ],
      ),
    ),
  );

  Widget _spaces(int i, DraftPart p) {
    DraftSpace? of(String k) => p.space.where((s) => s.kind == k).firstOrNull;
    void toggle(String k, bool on) => _touch(() {
      p.space.removeWhere((s) => s.kind == k);
      if (on) p.space.add(DraftSpace(k, lines: k == 'box' ? 6 : 4));
    });
    Widget chip(String k, String label) => FilterChip(
      key: Key('space:$i:$k'),
      label: Text(label),
      selected: of(k) != null,
      selectedColor: Ex.ink,
      checkmarkColor: Ex.white,
      labelStyle: Ex.text(size: 13.5, weight: FontWeight.w600, color: of(k) != null ? Ex.white : kBody),
      onSelected: (on) => toggle(k, on),
    );
    final lines = of('lines'), answer = of('answer'), box = of('box');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [chip('lines', 'Lines'), chip('answer', 'Answer'), chip('box', 'Box')]),
        if (lines != null) _count('Lines', lines, i, 'lines'),
        if (box != null) _count('Lines high', box, i, 'box'),
        if (answer != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(child: TextFormField(key: Key('before:$i'), initialValue: answer.before, decoration: _box('Before, like x ='), onChanged: (v) => answer.before = v)),
                const SizedBox(width: 8),
                Expanded(child: TextFormField(key: Key('after:$i'), initialValue: answer.after, decoration: _box('After, like cm'), onChanged: (v) => answer.after = v)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _count(String label, DraftSpace sp, int i, String k) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        SizedBox(
          width: 90,
          child: TextFormField(
            key: Key('count:$i:$k'),
            initialValue: '${sp.lines}',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _box(),
            onChanged: (v) => sp.lines = (int.tryParse(v) ?? 1).clamp(1, 40),
          ),
        ),
        const SizedBox(width: 10),
        Text(label, style: Ex.text(size: 13.5, color: kMuted)),
      ],
    ),
  );

  /// The question as a student sees it, then with the answer, rubric and mistakes (as staff do).
  Widget _preview() {
    final q = Question.of(_d.toBody());
    final lesson = _lesson ?? widget.existing?.lesson ?? '';
    Future<Uint8List?> load(String l, String m) async => _bytes[m] ?? widget.store.media(l, m);
    Widget card(String title, Widget child) => Container(
      constraints: const BoxConstraints(maxWidth: 760),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title.toUpperCase(), style: Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.6)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
    return Column(
      key: const Key('preview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        card('What the student sees', QuestionView(q: q, lesson: lesson, load: load)),
        card('With the answer', QuestionView(q: q, lesson: lesson, load: load, answers: true, spaces: false)),
      ],
    );
  }
}

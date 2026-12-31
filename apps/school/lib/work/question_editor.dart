// The editor of a question: its words, the options and the right one, the answer, and the marking points with their marks. The same page is used for the
// school's own questions and for one of Eduxal's (which then gets a version that belongs to this school alone), from wherever a teacher sees a question.
// What is saved is a NEW version: the old ones are never changed. The checks are the school's own (corrections.dart `bodyProblems`), told as you type.

import 'package:eduxal_core/content.dart' show letter;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../content/corrections.dart';
import '../content/store.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'widgets.dart';

/// One marking point being written.
class _PointEd {
  _PointEd(this.marks, String point, List<String> accept) : point = TextEditingController(text: point), accept = TextEditingController(text: accept.join('\n'));
  int marks;
  final TextEditingController point;
  final TextEditingController accept;
  void dispose() {
    point.dispose();
    accept.dispose();
  }
}

/// One part being written.
class _PartEd {
  _PartEd(Map<String, dynamic> p)
    : label = TextEditingController(text: '${p['label'] ?? ''}'),
      text = TextEditingController(text: '${p['text'] ?? ''}'),
      answer = TextEditingController(text: p['options'] == null ? '${p['answer'] ?? ''}' : ''),
      mistakes = TextEditingController(text: [for (final m in (p['mistakes'] as List? ?? const [])) '$m'].join('\n')),
      options = [for (final o in (p['options'] as List? ?? const [])) TextEditingController(text: '$o')],
      choice = p['options'] != null,
      right = p['options'] != null && p['answer'] is int ? p['answer'] as int : 0,
      points = [for (final r in (p['rubric'] as List? ?? const [])) _PointEd((((r as Map)['marks']) as num?)?.toInt() ?? 1, '${r['point'] ?? ''}', [for (final a in (r['accept'] as List? ?? const [])) '$a'])],
      kept = {for (final k in const ['figures', 'space']) if (p[k] != null) k: p[k]},
      wasChoice = p['options'] != null;
  final TextEditingController label, text, answer, mistakes;
  final List<TextEditingController> options;
  bool choice;
  final bool wasChoice;
  int right;
  final List<_PointEd> points;

  /// Pictures and answer space of the part, kept as they were.
  final Map<String, dynamic> kept;

  void dispose() {
    for (final c in [label, text, answer, mistakes, ...options]) {
      c.dispose();
    }
    for (final p in points) {
      p.dispose();
    }
  }

  List<String> _lines(String s) => [for (final l in s.split('\n')) if (l.trim().isNotEmpty) l.trim()];

  Map<String, dynamic> toJson({required bool several}) => {
    if (several || label.text.trim().isNotEmpty) 'label': label.text.trim(),
    if (text.text.trim().isNotEmpty) 'text': text.text.trim(),
    for (final e in kept.entries)
      if (!(e.key == 'space' && choice != wasChoice)) e.key: e.value,
    'marks': points.fold<int>(0, (a, p) => a + p.marks),
    if (choice) 'options': [for (final o in options) o.text.trim()],
    if (choice) 'answer': right else if (answer.text.trim().isNotEmpty) 'answer': answer.text.trim(),
    'rubric': [
      for (final p in points) {'marks': p.marks, 'point': p.point.text.trim(), if (_lines(p.accept.text).isNotEmpty) 'accept': _lines(p.accept.text)},
    ],
    if (_lines(mistakes.text).isNotEmpty) 'mistakes': _lines(mistakes.text),
  };
}

/// Opens the editor for a question at the version the teacher is looking at. Returns true when a new version was saved.
Future<bool> editQuestion(BuildContext context, {required String question, required String lesson, required String version, Published? published}) async {
  final s = School.of(context);
  if (!mayCorrect(s, lesson)) return false;
  return (await go<bool>(context, QuestionEditor(question: question, lesson: lesson, version: version, published: published))) == true;
}

class QuestionEditor extends StatefulWidget {
  const QuestionEditor({super.key, required this.question, required this.lesson, required this.version, this.published});
  final String question;
  final String lesson;

  /// The version being corrected: the new one is made from it.
  final String version;
  final Published? published;
  @override
  State<QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<QuestionEditor> {
  final _stem = TextEditingController();
  final _parts = <_PartEd>[];
  Map<String, dynamic>? _original;
  Object? _error;
  bool _saving = false, _touched = false;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final s = School.of(context);
    try {
      final raw = copyBody(await contentStoreFor(s.id).raw('questions', widget.question, widget.version));
      final parts = (raw['parts'] as List? ?? const []);
      if (!mounted) return;
      if (parts.any((p) => (p as Map)['rubric'] == null)) throw StateError('answers hidden');
      setState(() {
        _original = raw;
        _stem.text = '${raw['stem'] ?? ''}';
        _parts.addAll([for (final p in parts) _PartEd((p as Map).cast<String, dynamic>())]);
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _stem.dispose();
    for (final p in _parts) {
      p.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _body {
    final several = _parts.length > 1;
    return {
      for (final e in (_original ?? const <String, dynamic>{}).entries)
        if (e.key != 'parts' && e.key != 'stem') e.key: e.value,
      'stem': _stem.text.trim(),
      'parts': [for (final p in _parts) p.toJson(several: several)],
    };
  }

  void _change(VoidCallback f) => setState(() {
    _touched = true;
    f();
  });

  Future<void> _save() async {
    final s = School.of(context);
    setState(() => _saving = true);
    final why = await correctQuestion(
      s,
      question: widget.question,
      lesson: widget.lesson,
      parent: widget.version,
      body: _body,
      kind: widget.published?.kind ?? 0,
      difficulty: widget.published?.difficulty ?? 0,
      base: widget.published?.eduxal ?? widget.published?.version,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (why != null) return toast(why, bad: true);
    done('Saved as a new version. The old one is kept.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }

  Future<void> _leave() async {
    if (!_touched || await confirm(context, title: 'Leave without saving?', body: 'What you changed here is not saved.', yes: 'Leave', no: 'Stay', danger: true)) {
      if (mounted) Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return const DrillPage(title: 'Correct the question', children: [SizedBox(height: 16), Note('This question is not on this device yet, or you may not see its answers. Connect once and open it again.', tint: Tint.muted, key: Key('editorMissing'))]);
    }
    if (_original == null) return const DrillPage(title: 'Correct the question', children: [Padding(padding: EdgeInsets.all(40), child: Center(child: ExSpinner()))]);
    final problems = bodyProblems(_body);
    final marks = _parts.fold<int>(0, (a, p) => a + p.points.fold<int>(0, (b, x) => b + x.marks));
    final change = _touched;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: DrillPage(
        title: 'Correct the question',
        subtitle: 'Saved as a new version. The old one is kept.',
        action: _saving ? 'Saving…' : 'Save',
        onAction: _saving || problems.isNotEmpty || !change ? null : _save,
        children: [
          const SizedBox(height: 12),
          _card(
            'Question',
            [
              ExTextField(key: const Key('stem'), controller: _stem, minLines: 2, maxLines: 8, decoration: const InputDecoration(labelText: 'The words of the question'), onChanged: (_) => _change(() {})),
            ],
          ),
          for (final (i, p) in _parts.indexed) _part(i, p),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            key: const Key('addPart'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _parts.length >= 26 ? null : () => _change(() => _parts.add(_PartEd({'label': _parts.isEmpty ? '' : String.fromCharCode(97 + _parts.length), 'rubric': [{'marks': 1, 'point': ''}]}))),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Add a part'),
          ),
          const SizedBox(height: 14),
          Text('Total: ${plural(marks, 'mark')}', key: const Key('totalMarks'), style: Ex.text(size: 14, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (problems.isNotEmpty) ...[
            for (final x in problems.take(4)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Note(x, tint: Tint.amber, key: const Key('problem'))),
            if (problems.length > 4) Text('and ${problems.length - 4} more to put right', style: Ex.text(size: 13, color: kMuted)),
          ] else if (!change)
            const Note('Change what is wrong, then Save. Papers already printed keep the version they were printed with.', tint: Tint.muted),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _card(String title, List<Widget> children, {Widget? trailing}) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE3E6EE))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [Expanded(child: Text(title, style: Ex.heading(size: 15, weight: FontWeight.w800))), ?trailing]),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );

  Widget _part(int i, _PartEd p) {
    final several = _parts.length > 1;
    return _card(
      several ? 'Part ${p.label.text.trim().isEmpty ? i + 1 : p.label.text.trim()}' : 'Answer and marking',
      [
        if (several) ...[
          ExTextField(key: Key('label-$i'), controller: p.label, decoration: const InputDecoration(labelText: 'Label (a, b, i …)'), onChanged: (_) => _change(() {})),
          const SizedBox(height: 10),
        ],
        ExTextField(key: Key('text-$i'), controller: p.text, minLines: 1, maxLines: 6, decoration: const InputDecoration(labelText: 'Words of this part (if any)'), onChanged: (_) => _change(() {})),
        const SizedBox(height: 12),
        Segments<bool>(
          items: const [(false, 'Written answer'), (true, 'Choose an option')],
          value: p.choice,
          expand: false,
          onChanged: (v) => _change(() {
            p.choice = v;
            if (v && p.options.length < 2) {
              p.options.addAll([TextEditingController(), TextEditingController()]);
            }
          }),
        ),
        const SizedBox(height: 12),
        if (p.choice) ...[
          for (final (k, o) in p.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBtn(icon: p.right == k ? LucideIcons.circleCheck : LucideIcons.circle, label: p.right == k ? 'Right answer' : 'Make this the right answer', hint: 'Option ${letter(k)} is the right answer', on: p.right == k, onPressed: () => _change(() => p.right = k)),
                  const SizedBox(width: 8),
                  Expanded(child: ExTextField(key: Key('option-$i-$k'), controller: o, minLines: 1, maxLines: 4, decoration: InputDecoration(labelText: 'Option ${letter(k)}'), onChanged: (_) => _change(() {}))),
                  const SizedBox(width: 8),
                  IconBtn(
                    icon: LucideIcons.trash2,
                    label: 'Take out option ${letter(k)}',
                    onPressed: p.options.length <= 2
                        ? null
                        : () => _change(() {
                            p.options.removeAt(k).dispose();
                            // the right answer stays the same option; when it is the one taken out, it must be chosen again
                            if (p.right == k) {
                              p.right = -1;
                            } else if (p.right > k) {
                              p.right--;
                            }
                          }),
                  ),
                ],
              ),
            ),
          if (p.options.length < 8) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => _change(() => p.options.add(TextEditingController())), icon: const Icon(LucideIcons.plus, size: 18), label: const Text('Add an option'))),
        ] else
          ExTextField(key: Key('answer-$i'), controller: p.answer, minLines: 1, maxLines: 5, decoration: const InputDecoration(labelText: 'The right answer'), onChanged: (_) => _change(() {})),
        const SizedBox(height: 14),
        Text('Marking points', style: Ex.text(size: 13.5, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final (j, pt) in p.points.indexed) _point(i, j, p, pt),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(key: Key('addPoint-$i'), onPressed: p.points.length >= 50 ? null : () => _change(() => p.points.add(_PointEd(1, '', const []))), icon: const Icon(LucideIcons.plus, size: 18), label: const Text('Add a marking point')),
        ),
        const SizedBox(height: 6),
        ExTextField(key: Key('mistakes-$i'), controller: p.mistakes, minLines: 1, maxLines: 5, decoration: const InputDecoration(labelText: 'Common mistakes, one on each line (they earn nothing)'), onChanged: (_) => _change(() {})),
        const SizedBox(height: 8),
        Text('This part: ${plural(p.points.fold<int>(0, (a, x) => a + x.marks), 'mark')}', style: Ex.text(size: 13, color: kMuted)),
      ],
      trailing: several ? IconBtn(icon: LucideIcons.trash2, label: 'Take out this part', danger: true, onPressed: () => _change(() => _parts.removeAt(i).dispose())) : null,
    );
  }

  Widget _point(int i, int j, _PartEd p, _PointEd pt) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0xFFF7F8FB), borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconBtn(icon: LucideIcons.minus, label: 'One mark less', hint: 'One mark less for point ${j + 1}', onPressed: pt.marks <= 1 ? null : () => _change(() => pt.marks--)),
            SizedBox(width: 64, child: Text(plural(pt.marks, 'mark'), key: Key('marks-$i-$j'), textAlign: TextAlign.center, style: Ex.text(size: 14, weight: FontWeight.w700))),
            IconBtn(icon: LucideIcons.plus, label: 'One mark more', hint: 'One mark more for point ${j + 1}', onPressed: pt.marks >= 200 ? null : () => _change(() => pt.marks++)),
            const Spacer(),
            IconBtn(icon: LucideIcons.trash2, label: 'Take out marking point ${j + 1}', onPressed: p.points.length <= 1 ? null : () => _change(() => p.points.removeAt(j).dispose())),
          ],
        ),
        const SizedBox(height: 8),
        ExTextField(key: Key('point-$i-$j'), controller: pt.point, minLines: 1, maxLines: 4, decoration: InputDecoration(labelText: 'What earns this mark (point ${j + 1})'), onChanged: (_) => _change(() {})),
        const SizedBox(height: 8),
        ExTextField(key: Key('accept-$i-$j'), controller: pt.accept, minLines: 1, maxLines: 4, decoration: const InputDecoration(labelText: 'Other answers that also earn it, one on each line'), onChanged: (_) => _change(() {})),
      ],
    ),
  );
}

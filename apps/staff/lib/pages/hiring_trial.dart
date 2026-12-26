// Marking trials: a real question with errors planted in what the candidate sees. They mark it in the app
// and list what is wrong; staff compare that with the planted list and grade it out of 100.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart' show QuestionDoc, readQuestion, writeQuestion;
import 'content_media.dart';
import 'content_widgets.dart' show DocCard, QuestionView;
import 'hiring.dart' show treePlaceholder;
import 'question_editor.dart';
import 'staff_shared.dart';

const _questionKind = <int, String>{0: 'Multiple choice', 1: 'Short answer', 2: 'Structured', 3: 'Essay', 4: 'Practical'};
const _where = ['Question', 'Figure', 'Part text', 'Options', 'Model answer', 'Marking points', 'Answer space'];

String _str(Object? v) => v is String ? v : (v is num ? '$v' : '');

// ---------- a trial on the application ----------

class TrialCard extends StatelessWidget {
  const TrialCard({super.key, required this.t, required this.n, required this.chain, required this.onChanged});
  final Json t;
  final int n;
  final List<Place> chain;
  final void Function(Json app, String text) onChanged;

  List<Object?> get _found => t['found'] is List ? t['found'] as List : const [];
  bool get _hasFound => t['found'] is List;

  Future<void> _grade(BuildContext context) async {
    final planted = t.list('planted').length;
    final found = _found.length;
    Json? r;
    final ok = await openForm(
      context,
      title: 'Grade trial $n',
      intro: 'They found ${plural(found, 'thing')}; ${plural(planted, 'error was', 'errors were')} planted. Give a score out of 100.',
      submit: 'Save score',
      fields: [
        FieldSpec(
          'score',
          'Score (0 to 100)',
          type: FieldType.number,
          required: true,
          value: t.n('score') != null ? '${t.i('score')}' : '${((found / (planted < 1 ? 1 : planted)).clamp(0, 1) * 100).round()}',
        ),
      ],
      onSubmit: (v) async {
        final s = int.tryParse(v.text('score') ?? '');
        if (s == null || s < 0 || s > 100) throw bad('Score is a whole number from 0 to 100');
        r = await api.gradeTrial(t.str('id'), s);
      },
    );
    if (ok && r != null) onChanged(r!, 'Trial graded');
  }

  Future<void> _remove(BuildContext context) async {
    Json? r;
    final ok = await confirmAction(
      context,
      title: 'Remove trial $n?',
      body: 'The candidate no longer sees it. A trial they already handed in stays.',
      action: 'Remove trial',
      run: () async => r = await api.removeTrial(t.str('id')),
    );
    if (ok && r != null) onChanged(r!, 'Trial removed');
  }

  @override
  Widget build(BuildContext context) {
    final score = t.n('score');
    final submitted = t.i('submitted') > 0;
    final chip = score != null
        ? ToneChip('${score.toString()}/100', tone: score >= 50 ? Tone.ok : Tone.bad)
        : ToneChip(submitted ? 'To grade' : 'Not submitted', tone: submitted ? Tone.wait : Tone.off);
    final canGrade = submitted && session.can('trials', 'grade', chain);
    final planted = _list('Planted', [for (final p in t.list('planted')) _err(p.str('where'), p.str('error'))]);
    final listed = _hasFound && _found.isNotEmpty;
    final found = _list('Found by the candidate', numbered: listed, [
      if (!_hasFound)
        Text('Not submitted yet.', style: Ex.mutedSmall)
      else if (!listed)
        Text('Nothing flagged.', style: Ex.mutedSmall)
      else
        for (final f in _found)
          f is Map && (f.containsKey('where') || f.containsKey('error'))
              ? _err(_str(f['where']).isEmpty ? '—' : _str(f['where']), _str(f['error']))
              : Text(f is String ? f : jsonEncode(f), style: Ex.text(size: 13.5)),
    ]);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                RowIcon(LucideIcons.target, tone: score != null ? Tone.ok : (submitted ? Tone.wait : Tone.off), size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Trial $n', style: Ex.text(size: 15, weight: FontWeight.w600)),
                      Text(
                        'Set ${date(t.n('created'))} · ${submitted ? 'submitted ${ago(t.n('submitted'))}' : 'waiting for the candidate'}',
                        style: Ex.mutedSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                chip,
                if (canGrade) ...[
                  const SizedBox(width: 10),
                  score == null
                      ? Tip(icon: LucideIcons.clipboardCheck, label: 'Grade', size: 16, primary: true, onPressed: () => _grade(context))
                      : Tip(icon: LucideIcons.pencil, label: 'Change the score', size: 16, onPressed: () => _grade(context)),
                ],
                if (!submitted && session.can('trials', 'remove', chain)) ...[
                  const SizedBox(width: 6),
                  Tip(icon: LucideIcons.trash2, label: 'Remove this trial', size: 16, danger: true, onPressed: () => _remove(context)),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Ex.line2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: planted),
                const SizedBox(width: 14),
                Expanded(child: found),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(String title, List<Widget> items, {bool numbered = true}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted),
      ),
      const SizedBox(height: 4),
      for (final (k, w) in items.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (numbered) SizedBox(width: 22, child: Text('${k + 1}.', style: Ex.mutedSmall)),
              Expanded(child: w),
            ],
          ),
        ),
    ],
  );

  Widget _err(String where, String error) => Text.rich(
    TextSpan(
      style: Ex.text(size: 13.5),
      children: [
        TextSpan(
          text: where,
          style: Ex.text(size: 13.5, weight: FontWeight.w700),
        ),
        TextSpan(text: ': $error'),
      ],
    ),
  );
}

// ---------- setting a trial ----------

/// Picks a question, edits what the candidate sees to plant errors, and lists them. Pops with the application.
class TrialForm extends StatefulWidget {
  const TrialForm({super.key, required this.app, required this.opening});
  final Json app;
  final Json opening;
  @override
  State<TrialForm> createState() => _TrialFormState();
}

class _TrialFormState extends State<TrialForm> with SheetForm {
  late final String? _subject = widget.opening.s('subject');
  late final List<String> _levels = _subject != null ? const ['topics', 'lessons'] : const ['curriculums', 'grades', 'subjects', 'topics', 'lessons'];
  String? _lesson;
  Future<List<Json>>? _questions;
  List<Json> _qs = const [];
  String _questionId = '';

  /// The question's saved content, the starting point of what the candidate sees.
  Future<Json?>? _saved;

  /// What the candidate sees: the saved question with the planted errors.
  QuestionDoc? _shown;
  bool _edited = false;
  final _planted = <(TextEditingController, TextEditingController)>[(TextEditingController(text: 'Question'), TextEditingController())];

  Json? get _question => _qs.where((q) => q.str('id') == _questionId).firstOrNull;

  @override
  void dispose() {
    for (final c in [
      for (final p in _planted) ...[p.$1, p.$2],
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _pickLesson(String? id) => setState(() {
    _lesson = id;
    _questionId = '';
    _saved = null;
    _questions = id == null
        ? null
        : api.questions(id).then((l) {
            final open = l.where((q) => q.i('status') != 3).toList();
            if (mounted && _lesson == id) setState(() => _qs = open);
            return open;
          });
    _qs = const [];
  });

  void _pickQuestion(String id) => setState(() {
    _questionId = id;
    _shown = null;
    _edited = false;
    _saved = id.isEmpty ? null : _loadSaved(id);
  });

  Future<Json?> _loadSaved(String id) async {
    final v = await api.versions('questions', id);
    final ver = v.s('current') ?? v.list('items').firstOrNull?.s('version');
    final content = ver == null ? null : (await api.version('questions', id, ver)).obj('content');
    if (mounted && _questionId == id) {
      setState(() => _shown = readQuestion(content));
    }
    return content;
  }

  Future<void> _submit() async {
    final q = _question;
    if (q == null) return fail('Pick the question to use');
    final rows = [
      for (final p in _planted)
        if (p.$1.text.trim().isNotEmpty || p.$2.text.trim().isNotEmpty) {'where': p.$1.text.trim(), 'error': p.$2.text.trim()},
    ];
    if (rows.isEmpty) return fail('List at least one planted error');
    if (rows.any((p) => p['where']!.isEmpty || p['error']!.isEmpty)) return fail('Each planted error needs where it is and what is wrong');
    final shown = _shown;
    if (shown == null || shown.stem.trim().isEmpty) return fail('The question the candidate sees needs a stem');
    if (!_edited) return fail('Edit what the candidate sees to plant the errors');
    await run(() async {
      final content = writeQuestion(shown);
      final r = await api.assignTrial(widget.app.str('id'), {'question': q.str('id'), 'planted': rows, 'content': content});
      if (mounted) Navigator.of(context).pop(r);
    });
  }

  @override
  Widget build(BuildContext context) => FormFrame(
    title: 'Set a marking trial',
    intro:
        'Pick a real question, plant errors in what ${widget.app.str('user_name')} will see, and list them here. '
        'They mark it in the app and say what is wrong; you compare and grade.',
    error: error,
    busy: busy,
    submit: 'Set trial',
    onSubmit: _question == null ? null : _submit,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GroupLabel('Question'),
          if (!session.canAny('curriculums', 'view'))
            const Hint('You need access to the curriculum to pick a question.')
          else ...[
            NodeCascade(
              levels: _levels,
              from: _subject == null ? null : (level: 'subjects', id: _subject),
              placeholder: (i, rows, failed) => treePlaceholder(_levels, i, rows, failed),
              onChanged: (p) => _pickLesson(p.last?.str('id')),
            ),
            if (_lesson != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FutureBuilder<List<Json>>(
                  future: _questions,
                  builder: (c, s) => SelectBox<String>(
                    value: _questionId,
                    options: [
                      ('', s.connectionState != ConnectionState.done ? 'Loading…' : (_qs.isNotEmpty ? 'Question…' : 'This lesson has no questions')),
                      for (final (k, q) in _qs.indexed) (q.str('id'), _questionLine(k, q)),
                    ],
                    onChanged: _pickQuestion,
                  ),
                ),
              ),
            if (_subject != null) Hint('From ${widget.opening.str('subject_name')}, the subject of this opening.'),
          ],
        ],
      ),
      if (_questionId.isNotEmpty)
        FutureBuilder<Json?>(
          future: _saved,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Skeleton(rows: 1, height: 120);
            final shown = _shown;
            if (shown == null) return const Hint('This question has no saved version yet.');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(child: GroupLabel('What the candidate sees')),
                    Tip(
                      icon: LucideIcons.pencil,
                      label: 'Edit what the candidate sees',
                      onPressed: () async {
                        final d = await openQuestionDraft(context, lesson: _lesson!, initial: shown, title: 'What the candidate sees');
                        if (d != null && mounted) {
                          setState(() {
                            _shown = d;
                            _edited = true;
                          });
                        }
                      },
                    ),
                  ],
                ),
                MediaScope(
                  lesson: _lesson,
                  child: DocCard(dense: true, child: QuestionView(doc: shown)),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _edited ? 'Edited. The saved question itself does not change.' : 'Edit it to plant the errors. The saved question itself does not change.',
                    style: Ex.mutedSmall,
                  ),
                ),
              ],
            );
          },
        ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GroupLabel('Planted errors'),
          for (final (k, p) in _planted.indexed) _plantRow(k, p),
          if (_planted.length < 20)
            Align(
              alignment: Alignment.centerLeft,
              child: Tip(
                icon: LucideIcons.listPlus,
                label: 'Add an error',
                size: 16,
                onPressed: () => setState(() => _planted.add((TextEditingController(), TextEditingController()))),
              ),
            ),
        ],
      ),
    ],
  );

  String _questionLine(int k, Json q) {
    final stem = q.str('stem');
    final short = stem.isEmpty ? 'No text yet' : (stem.length > 70 ? '${stem.substring(0, 70)}…' : stem);
    return '${k + 1}. $short · ${_questionKind[q.i('kind')] ?? 'Question'} · ${plural(q.i('marks'), 'mark')}';
  }

  /// Where the error is (with the usual places to pick from) and what is wrong.
  Widget _plantRow(int k, (TextEditingController, TextEditingController) p) {
    final where = TextField(
      controller: p.$1,
      maxLength: 60,
      decoration: InputDecoration(
        hintText: 'Where',
        counterText: '',
        suffixIcon: PopupMenuButton<String>(
          tooltip: 'Usual places',
          icon: const Icon(Icons.arrow_drop_down),
          onSelected: (w) => setState(() => p.$1.text = w),
          itemBuilder: (c) => [for (final w in _where) PopupMenuItem(value: w, child: Text(w))],
        ),
      ),
    );
    final what = TextField(
      controller: p.$2,
      maxLength: 400,
      decoration: const InputDecoration(hintText: 'What is wrong', counterText: ''),
    );
    // Ghost, as the web's small trash button.
    final remove = IconButton(
      tooltip: 'Remove',
      icon: const Icon(Icons.delete_outline, size: 18),
      color: Ex.muted,
      onPressed: _planted.length == 1
          ? null
          : () => setState(() {
              final gone = _planted.removeAt(k);
              gone.$1.dispose();
              gone.$2.dispose();
            }),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: isWide(context)
          ? Row(
              children: [
                SizedBox(width: 180, child: where),
                const SizedBox(width: 8),
                Expanded(child: what),
                const SizedBox(width: 6),
                remove,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: where),
                    const SizedBox(width: 6),
                    remove,
                  ],
                ),
                const SizedBox(height: 6),
                what,
              ],
            ),
    );
  }
}

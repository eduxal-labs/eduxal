// The lesson's question bank (mirrors the questions half of dashboard/src/pages/Lesson.tsx): the list,
// one question (?q=<id>) in a side panel on desktop or a page on phones, and the question editor.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_widgets.dart';
import 'jobs_widgets.dart';

class QuestionsTab extends StatefulWidget {
  const QuestionsTab({super.key, required this.lesson, required this.chain, required this.questions, required this.error, required this.reload, this.openId});
  final Json lesson;
  final List<Place> chain;
  final List<Json>? questions;
  final Object? error;
  final Future<void> Function() reload;

  /// `?q=<id>`: the question to show.
  final String? openId;
  @override
  State<QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends State<QuestionsTab> {
  bool _retired = false;
  String? _opened;

  List<Place> _chainOf(String q) => [...widget.chain, (scope: 8, object: q)];
  bool get _lessonRetired => widget.lesson.i('status') == 3;
  bool get _canAdd => session.can('questions', 'draft', widget.chain) && !_lessonRetired;

  @override
  void initState() {
    super.initState();
    _syncOpen();
  }

  @override
  void didUpdateWidget(covariant QuestionsTab old) {
    super.didUpdateWidget(old);
    _syncOpen();
  }

  /// Opens the question named in the address once; closing it takes ?q away.
  void _syncOpen() {
    final id = widget.openId;
    if (id == null || id == _opened) return;
    _opened = id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await openPanel<void>(
        context,
        wide: true,
        title: 'Question',
        builder: (_) => QuestionPanel(
          id: id,
          row: widget.questions?.where((x) => x.str('id') == id).firstOrNull,
          lessonId: widget.lesson.str('id'),
          chain: _chainOf(id),
          lessonRetired: _lessonRetired,
          onChanged: widget.reload,
        ),
      );
      _opened = null;
      if (mounted && widget.openId == id) setQuery(context, {'q': null});
    });
  }

  Future<void> _add() async {
    final id = await openQuestionEditor(context, lesson: widget.lesson.str('id'), canSubmit: session.can('questions', 'submit for review', widget.chain));
    if (id == null || !mounted) return;
    forget();
    await widget.reload();
    if (mounted) setQuery(context, {'q': id});
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.questions;
    final retiredCount = (all ?? const []).where((q) => q.i('status') == 3).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          'Questions',
          top: 0,
          trailing: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (retiredCount > 0)
                FilterChip(selected: _retired, onSelected: (v) => setState(() => _retired = v), label: Text('Retired (${n(retiredCount)})')),
              if (_canAdd)
                PageFab(
                  fab: FabButton(icon: Icons.add, label: 'Add a question', onPressed: _add),
                ),
            ],
          ),
        ),
        if (widget.error != null && all == null)
          ErrorState(error: widget.error, retry: widget.reload)
        else if (all == null)
          const Skeleton(rows: 4, height: 64)
        else
          _list(all.where((q) => _retired || q.i('status') != 3).toList()),
      ],
    );
  }

  Widget _list(List<Json> list) {
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.layers_outlined,
        title: 'No questions yet',
        body: _canAdd ? 'Add questions with the add button. Each one is reviewed like the lesson.' : 'Nobody has written questions for this lesson.',
      );
    }
    return Column(
      children: [
        Group(
          children: [
            for (final (i, q) in list.indexed)
              Opacity(
                opacity: q.i('status') == 3 ? 0.6 : 1,
                child: LineTile(
                  selected: widget.openId == q.str('id'),
                  onTap: () => setQuery(context, {'q': q.str('id')}),
                  leading: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      '${i + 1}',
                      style: Ex.text(size: 13, weight: FontWeight.w700, color: Ex.muted),
                    ),
                  ),
                  title: q.str('stem').isEmpty
                      ? Text('No text yet', style: Ex.text(color: Ex.muted))
                      : Text(
                          q.str('stem'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Ex.text(weight: FontWeight.w500),
                        ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusChip(label(questionKind, q.i('kind'))),
                        Text(marksText(q.i('marks')), style: Ex.mutedSmall),
                        Difficulty(q.i('difficulty')),
                        if (q.i('source') == 1) const ToneChip('AI', tone: Tone.info),
                      ],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusChip(label(contentStatus, q.i('status'))),
                      if (isWide(context)) const Icon(Icons.chevron_right, color: Ex.faint),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------- one question ----------

class QuestionPanel extends StatefulWidget {
  const QuestionPanel({
    super.key,
    required this.id,
    this.row,
    required this.lessonId,
    required this.chain,
    required this.lessonRetired,
    required this.onChanged,
  });
  final String id;
  final Json? row;
  final String lessonId;
  final List<Place> chain;
  final bool lessonRetired;
  final Future<void> Function() onChanged;
  @override
  State<QuestionPanel> createState() => _QuestionPanelState();
}

class _QuestionPanelState extends State<QuestionPanel> {
  Json? _row;
  ItemData? _it;
  Object? _error;
  Mode _mode = Mode.draft;
  Json? _viewing; // an older version's info, when one is open
  Future<Json>? _old;
  bool _busy = false;

  Json? get _q => _row ?? widget.row;
  int get _status => _q?.i('status') ?? 0;
  bool _may(String a) => session.can('questions', a, widget.chain);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forgetCache = false}) async {
    if (forgetCache) forget();
    try {
      final r = await Future.wait<Object>([api.question(widget.id), loadItem('questions', widget.id)]);
      if (mounted) {
        setState(() {
          _row = r[0] as Json;
          _it = r[1] as ItemData;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _changed() async {
    await _load(forgetCache: true);
    await widget.onChanged();
  }

  void _act(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() => _act(() async {
    await api.submit('questions', widget.id, _it!.latest!.str('version'));
    toast('Question sent for review');
    await _changed();
  });

  void _publish() => confirmAction(
    context,
    title: 'Publish this question now?',
    body: 'It goes live without waiting for three approvals.',
    action: 'Publish now',
    danger: false,
    run: () async {
      await api.publish('questions', widget.id, _it!.latest!.str('version'));
      toast('Question published');
      await _changed();
    },
  );

  void _retire() => confirmAction(
    context,
    title: 'Retire this question?',
    body: 'It leaves the question bank and any review in progress stops. Its versions and reviews are kept.',
    action: 'Retire question',
    run: () async {
      await api.retireQuestion(widget.id);
      toast('Question retired');
      await _changed();
    },
  );

  Future<void> _edit() async {
    final src = _it?.draft ?? _it?.liveDoc;
    final id = await openQuestionEditor(
      context,
      lesson: widget.lessonId,
      question: _q,
      initial: readQuestion(src?.obj('content')),
      canSubmit: session.can('questions', 'submit for review', widget.chain),
    );
    if (id != null) await _changed();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    final it = _it;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (q != null) _head(q, it),
        const SizedBox(height: 14),
        if (_error != null)
          ErrorState(error: _error, retry: _changed)
        else if (it == null || q == null)
          const Skeleton(rows: 4, height: 64)
        else
          ..._body(q, it),
      ],
    );
  }

  Widget _head(Json q, ItemData? it) {
    final live = _status != 3;
    final wide = isWide(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Question', style: Ex.heading(size: 21)),
              const SizedBox(height: 3),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(label(questionKind, q.i('kind'))),
                  Text(marksText(q.i('marks')), style: Ex.mutedSmall),
                  Difficulty(q.i('difficulty')),
                  Text('${sourceName(q['source'])} · added ${ago(q.n('created'))}', style: Ex.mutedSmall),
                ],
              ),
            ],
          ),
        ),
        if (live && _may('edit') && !widget.lessonRetired) ...[
          SizedBox(width: wide ? 14 : 8),
          Tip(icon: Icons.edit_outlined, label: 'Edit (saves a new version)', onPressed: it == null ? null : _edit),
        ],
        if (live && _may('retire')) ...[
          SizedBox(width: wide ? 14 : 8),
          Tip(icon: Icons.delete_outline, label: 'Retire question', danger: true, onPressed: _retire),
        ],
        if (live && it?.latest != null && session.can('jobs', 'start AI run', widget.chain)) ...[
          SizedBox(width: wide ? 14 : 8),
          // Phones: a 40px round button, as the web's .ai-try-btn; wider screens show the label.
          if (wide)
            Tooltip(
              message: 'Try marking a sample answer',
              child: OutlinedButton(
                onPressed: () => openTryMarking(context, q),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.auto_awesome_outlined, size: 16), SizedBox(width: 8), Text('Try marking')],
                ),
              ),
            )
          else
            Tip(icon: Icons.auto_awesome_outlined, label: 'Try marking a sample answer', onPressed: () => openTryMarking(context, q)),
        ],
        // Room for the panel's floating close button.
        const SizedBox(width: 50),
      ],
    );
  }

  List<Widget> _body(Json q, ItemData it) {
    final showPublish = _may('publish') && it.pending && _status != 3;
    final showSubmit = _may('submit for review') && it.pending && _status == 0;
    return [
      // As the web's state bar: status on the left, publish and submit on the right.
      StateBar(
        status: StatusLine(status: _status, item: it),
        actions: [
          if (showPublish) OutlinedButton.icon(onPressed: _busy ? null : _publish, icon: const Icon(Icons.check, size: 16), label: const Text('Publish now')),
          if (showSubmit)
            FilledButton.icon(onPressed: _busy ? null : _submit, icon: const Icon(Icons.send_outlined, size: 16), label: const Text('Submit for review')),
        ],
      ),
      if (it.verdicts.isNotEmpty) ...[const SizedBox(height: 10), VerdictList(reviews: it.verdicts)],
      if (canReview(widget.chain, _status, it.review))
        ReviewBox(kind: 'questions', object: widget.id, version: it.review!.str('version'), chain: widget.chain, onDone: (_) => _changed()),
      const SizedBox(height: 16),
      if (_viewing != null) _older(q) else _current(q, it),
      const SizedBox(height: 6),
      Details(
        summary: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Versions '),
              TextSpan(
                text: '(${n(it.items.length)})',
                style: Ex.text(color: Ex.muted),
              ),
            ],
          ),
        ),
        child: VersionList(
          items: it.items,
          needed: it.needed,
          selected: _viewing?.s('version'),
          onOpen: (v) => setState(() {
            final latest = v.s('version') == it.latest?.s('version');
            _viewing = latest ? null : v;
            _old = latest ? null : fetchVersion('questions', widget.id, v.str('version'));
          }),
        ),
      ),
    ];
  }

  Widget _older(Json q) {
    final v = _viewing!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text('Viewing an older version · ${v.s('author_name') ?? sourceName(v['source'])} · ${dateTime(v.n('created'))}', style: Ex.mutedSmall),
            TextButton(onPressed: () => setState(() => _viewing = null), child: const Text('Back to latest')),
          ],
        ),
        FutureBuilder<Json>(
          future: _old,
          builder: (context, snap) => snap.data == null
              ? (snap.hasError ? ErrorState(error: snap.error) : const Skeleton(rows: 2))
              : ContentView(kind: 'questions', content: snap.data!.obj('content'), qkind: q.i('kind'), marks: q.i('marks')),
        ),
      ],
    );
  }

  Widget _current(Json q, ItemData it) {
    final both = it.draftV != null && it.live != null;
    final switcher = both ? ModeSwitch(value: _mode, onChanged: (m) => setState(() => _mode = m)) : null;
    if (both && _mode == Mode.compare) {
      return Column(
        children: [
          switcher!,
          SideBySide(kind: 'questions', qkind: q.i('kind'), left: ('Live', it.liveDoc?.obj('content')), right: ('Latest draft', it.draft?.obj('content'))),
        ],
      );
    }
    final v = _mode == Mode.live || it.draftV == null ? it.liveDoc : it.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?switcher,
        if (v == null)
          Text('No version saved yet.', style: Ex.text(color: Ex.muted))
        else
          ContentView(kind: 'questions', content: v.obj('content'), qkind: q.i('kind'), marks: q.i('marks')),
      ],
    );
  }
}

// ---------- the question editor ----------

/// Adds a question, or edits one (saving a new version when the content changed). Resolves to its id once saved.
Future<String?> openQuestionEditor(BuildContext context, {required String lesson, Json? question, QuestionDoc? initial, required bool canSubmit}) =>
    openSheet<String>(
      context,
      builder: (_) => _QuestionEditor(lesson: lesson, question: question, initial: initial, canSubmit: canSubmit),
    );

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({required this.lesson, this.question, this.initial, required this.canSubmit});
  final String lesson;
  final Json? question;
  final QuestionDoc? initial;
  final bool canSubmit;
  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  late final QuestionDoc _start = widget.initial ?? QuestionDoc(options: ['', '', '', '']);
  late int _kind = widget.question?.i('kind') ?? 0;
  late final _marks = TextEditingController(text: '${widget.question?.n('marks') ?? 1}');
  late int _difficulty = widget.question?.n('difficulty') ?? 2;
  late final _stem = TextEditingController(text: _start.stem);
  late final List<TextEditingController> _options = (_start.options.isNotEmpty ? _start.options : ['', '', '', ''])
      .map((o) => TextEditingController(text: o))
      .toList();
  late int? _correct = _start.correct;
  late final _answer = TextEditingController(text: _start.answer);
  late final _scheme = TextEditingController(text: _start.scheme);
  bool _busy = false;
  String _error = '';
  bool _duplicate = false;

  @override
  void dispose() {
    for (final c in [_marks, _stem, _answer, _scheme, ..._options]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setKind(int k) => setState(() {
    _kind = k;
    if (k == 0 && _options.length < 2) {
      for (final c in _options) {
        c.dispose();
      }
      _options
        ..clear()
        ..addAll(List.generate(4, (_) => TextEditingController()));
    }
  });

  QuestionDoc get _doc => QuestionDoc(
    stem: _stem.text,
    options: _options.map((c) => c.text).toList(),
    correct: _correct,
    answer: _answer.text,
    scheme: _scheme.text,
    extra: _start.extra,
  );

  Future<void> _save(bool submit) async {
    setState(() {
      _error = '';
      _duplicate = false;
    });
    final m = int.tryParse(_marks.text.trim());
    if (_stem.text.trim().isEmpty) return setState(() => _error = 'Write the question.');
    if (m == null || m < 1 || m > 200) return setState(() => _error = 'Marks must be a whole number from 1 to 200.');
    if (_kind == 0) {
      final filled = _options.map((c) => c.text.trim()).toList();
      if (filled.where((o) => o.isNotEmpty).length < 2 || filled.any((o) => o.isEmpty)) {
        return setState(() => _error = 'Give at least two options and fill or remove the empty ones.');
      }
      if (_correct == null || _correct! >= _options.length) return setState(() => _error = 'Mark the correct option.');
    }
    final content = writeQuestion(_doc, _kind);
    setState(() => _busy = true);
    try {
      final q = widget.question;
      String id;
      String? version;
      if (q == null) {
        final r = await api.createQuestion(widget.lesson, {'kind': _kind, 'marks': m, 'difficulty': _difficulty, 'content': content});
        id = r.str('id');
        version = r.s('version');
      } else {
        id = q.str('id');
        if (q.i('kind') != _kind || q.i('marks') != m || q.i('difficulty') != _difficulty) {
          await api.updateQuestion(id, {'kind': _kind, 'marks': m, 'difficulty': _difficulty});
        }
        final before = widget.initial == null ? null : writeQuestion(widget.initial!, q.i('kind'));
        if (before == null || !sameJson(content, before) || q.i('kind') != _kind) version = (await api.saveVersion('questions', id, content)).s('version');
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

  @override
  Widget build(BuildContext context) {
    final editing = widget.question != null;
    final title = editing ? 'Edit question' : 'Add a question';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHead(title, onClose: _busy ? null : () => Navigator.of(context).pop()),
          if (editing)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Saving makes a new version for review. The live version stays until a new one is approved.',
                style: Ex.text(size: 14, color: Ex.muted),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<int>(
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kind'),
                  items: [
                    for (final k in [0, 1, 2, 3, 4]) DropdownMenuItem(value: k, child: Text(questionKind[k]!.$1)),
                  ],
                  onChanged: (k) => k == null ? null : _setKind(k),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _marks,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Marks'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Difficulty', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          FilterTabs<int>(value: _difficulty, options: [for (var d = 1; d <= 5; d++) (d, '$d', null)], onChanged: (d) => setState(() => _difficulty = d)),
          Text('1 is easiest, 5 hardest.', style: Ex.text(size: 12.5, color: Ex.muted)),
          const SizedBox(height: 14),
          TextField(
            controller: _stem,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => _duplicate ? setState(() => _duplicate = false) : null,
            decoration: InputDecoration(labelText: 'Question', alignLabelWithHint: true, errorText: _duplicate ? 'Same wording as another question' : null),
          ),
          if (_kind == 0) _optionsField(),
          if (_kind != 0) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _answer,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Model answer (optional)', alignLabelWithHint: true),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _scheme,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(
              labelText: 'Marking scheme',
              alignLabelWithHint: true,
              hintText: _kind == 0 ? 'e.g. 1 mark for the correct option' : 'Where each mark is earned, one point per line',
            ),
          ),
          if (_error.isNotEmpty) FormError(_error),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
              if (widget.canSubmit) OutlinedButton(onPressed: _busy ? null : () => _save(true), child: const Text('Save and submit')),
              FilledButton(
                onPressed: _busy ? null : () => _save(false),
                child: Text(
                  _busy
                      ? 'Saving…'
                      : editing
                      ? 'Save'
                      : 'Add question',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _optionsField() => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Options (pick the correct one)', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
        RadioGroup<int>(
          groupValue: _correct,
          onChanged: (v) => setState(() => _correct = v),
          child: Column(
            children: [
              for (final (i, c) in _options.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Tooltip(
                        message: 'Option ${letter(i)} is correct',
                        child: Radio<int>(value: i),
                      ),
                      SizedBox(
                        width: 20,
                        child: Text(letter(i), style: Ex.text(weight: FontWeight.w700)),
                      ),
                      Expanded(
                        child: TextField(
                          controller: c,
                          decoration: InputDecoration(hintText: 'Option ${letter(i)}', isDense: true),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove option',
                        onPressed: _options.length <= 2
                            ? null
                            : () => setState(() {
                                _options.removeAt(i).dispose();
                                final cur = _correct;
                                _correct = cur == null || cur == i ? null : (cur > i ? cur - 1 : cur);
                              }),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (_options.length < 8) TextButton(onPressed: () => setState(() => _options.add(TextEditingController())), child: const Text('Add an option')),
      ],
    ),
  );
}

// The lesson page in the Curriculum drill-down (mirrors dashboard/src/pages/Lesson.tsx): its facts, its
// content (live and latest draft, editor, submit, publish, review), its question bank (lesson_questions.dart),
// every saved version, and AI checks (jobs_widgets.dart). Each action is checked against the caller's roles
// on the lesson's chain (curriculum > grade > subject > topic > lesson); a question adds itself to it.

import 'package:eduxal_core/content.dart' as cx;
import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../route_args.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_media.dart';
import 'content_widgets.dart';
import 'lesson_editor.dart';
import 'jobs_widgets.dart';
import 'lesson_questions.dart';
import 'voice.dart';

/// The lesson's facts, then its workspace.
class LessonDetail extends StatelessWidget {
  const LessonDetail({super.key, required this.lesson, required this.chain, required this.args, required this.onChanged});
  final Json lesson;
  final List<Place> chain;
  final RouteArgs args;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final l = lesson;
    final content = l.s('content');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // As the web's .facts.wide: one row of cells between two lines (two columns on phones).
        FactsRow([
          ('Status', StatusChip(label(contentStatus, l.i('status')))),
          ('Planned length', Text(l.i('minutes') > 0 ? '${l.i('minutes')} min' : '—')),
          ('Live version', content == null ? const Text('None yet') : Tooltip(message: content, child: Text(date(versionTime(content))))),
          ('Updated', Text(ago(l.n('updated')))),
        ]),
        const SizedBox(height: 18),
        LessonWorkspace(lesson: l, chain: chain, args: args, onChanged: onChanged),
      ],
    );
  }
}

/// The web's .facts.wide: cells at least 160 wide in one band between two lines; phones get two
/// columns with a line under each cell (the web's .facts).
class FactsRow extends StatelessWidget {
  const FactsRow(this.facts, {super.key});
  final List<(String, Widget)> facts;
  @override
  Widget build(BuildContext context) => FactCard(facts);
}

const _tabs = ['content', 'questions', 'versions', 'ai'];

/// Tabs (?tab=questions|versions|ai) over the lesson's content, questions, versions and AI checks.
class LessonWorkspace extends StatefulWidget {
  const LessonWorkspace({super.key, required this.lesson, required this.chain, required this.args, required this.onChanged});
  final Json lesson;
  final List<Place> chain;
  final RouteArgs args;
  final VoidCallback onChanged;
  @override
  State<LessonWorkspace> createState() => _LessonWorkspaceState();
}

class _LessonWorkspaceState extends State<LessonWorkspace> {
  // The question bank is loaded here, so the Questions tab shows its count from any tab.
  List<Json>? _qs;
  Object? _qsError;

  String get _id => widget.lesson.str('id');

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void didUpdateWidget(covariant LessonWorkspace old) {
    super.didUpdateWidget(old);
    if (old.lesson.str('id') != _id) {
      _qs = null;
      _loadQuestions();
    }
  }

  Future<void> _loadQuestions() async {
    final id = _id;
    try {
      final r = await api.questions(id);
      if (mounted && id == _id) {
        setState(() {
          _qs = r;
          _qsError = null;
        });
      }
    } catch (e) {
      if (mounted && id == _id) setState(() => _qsError = e);
    }
  }

  /// AI checks: for those who may read runs or start them here.
  bool get _ai => session.canAny('jobs', 'view') || session.can('jobs', 'start AI run', widget.chain);

  String get _tab {
    final t = widget.args.q('tab');
    return _tabs.contains(t) && (t != 'ai' || _ai) ? t! : 'content';
  }

  @override
  Widget build(BuildContext context) {
    final count = _qs?.where((q) => q.i('status') != 3).length;
    final tab = _tab;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilterTabs<String>(
          value: tab,
          options: [
            ('content', 'Content', null),
            ('questions', 'Questions', count == null ? null : n(count)),
            ('versions', 'Versions', null),
            if (_ai) ('ai', 'AI checks', null),
          ],
          onChanged: (v) => setQuery(context, {'tab': v == 'content' ? null : v, 'q': null}),
        ),
        const SizedBox(height: 16),
        MediaScope(
          lesson: _id,
          child: switch (tab) {
            'questions' => QuestionsTab(
              key: ValueKey('q$_id'),
              lesson: widget.lesson,
              chain: widget.chain,
              questions: _qs,
              error: _qsError,
              reload: _loadQuestions,
              openId: widget.args.q('q'),
            ),
            'versions' => VersionsTab(key: ValueKey('v$_id'), kind: 'lessons', id: _id, title: widget.lesson.str('name')),
            'ai' => LessonAi(key: ValueKey('ai$_id'), lesson: _id, chain: widget.chain),
            _ => ContentTab(key: ValueKey('c$_id'), lesson: widget.lesson, chain: widget.chain, onChanged: widget.onChanged),
          },
        ),
      ],
    );
  }
}

// ---------- content ----------

class ContentTab extends StatefulWidget {
  const ContentTab({super.key, required this.lesson, required this.chain, required this.onChanged});
  final Json lesson;
  final List<Place> chain;
  final VoidCallback onChanged;
  @override
  State<ContentTab> createState() => _ContentTabState();
}

class _ContentTabState extends State<ContentTab> {
  ItemData? _it;
  Object? _error;
  Mode _mode = Mode.draft;
  bool _editing = false;

  /// Editing a sent-back version under your fix hold (released if you leave without saving).
  bool _fixing = false;
  int _fixRound = 0;

  /// A sent-back version: take the fix hold first, so nobody else fixes it at the same time (Geek, Dec 26).
  Future<void> _write(ItemData it) async {
    if (it.sentBack && _status == 0) {
      setState(() => _busy = true);
      final ok = await startFix('lessons', _id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fixRound++;
        if (ok) (_editing = true, _fixing = true);
      });
      return;
    }
    setState(() => _editing = true);
  }

  bool _busy = false;

  String get _id => widget.lesson.str('id');
  int get _status => widget.lesson.i('status');
  bool _may(String a) => session.can('lessons', a, widget.chain);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh({bool forgetCache = false}) async {
    if (forgetCache) forget();
    try {
      final it = await loadItem('lessons', _id);
      if (mounted) {
        setState(() {
          _it = it;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _changed() async {
    await _refresh(forgetCache: true);
    widget.onChanged();
  }

  Future<void> _act(Future<void> Function() run) async {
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

  Future<void> _save(LessonDoc doc, bool submit) async {
    final r = await api.saveVersion('lessons', _id, writeLesson(doc));
    if (submit) await api.submit('lessons', _id, r.str('version'));
    toast(submit ? 'Saved and sent for review' : 'Saved as a new draft version');
    setState(() {
      _editing = false;
      _fixing = false; // saving ended the fix hold
      _mode = Mode.draft;
    });
    await _changed();
  }

  Future<void> _recordVoice(ItemData it, String videoId) async {
    if (_busy) return;
    final base = readLesson(it.draft?.obj('content') ?? it.liveDoc?.obj('content'), widget.lesson.str('name'));
    if (it.sentBack && _status == 0) {
      setState(() => _busy = true);
      final ok = await startFix('lessons', _id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fixRound++;
        if (ok) _fixing = true;
      });
      if (!ok) return;
    }
    final saved = await openVoice(
      context,
      lesson: _id,
      media: videoId,
      title: base.title,
      canSubmit: _may('submit for review'),
      inReview: _status == 1,
      words: cx.ScriptLine.listOf(base.media[videoId]?['script']),
      onSave: (joined, submit) async {
        final doc = withVoice(base, videoId, joined);
        final problem = lessonProblem(doc);
        if (problem != null) throw problem;
        await _save(doc, submit);
      },
    );
    if (saved != true && _fixing) {
      endFix('lessons', _id);
      if (mounted) setState(() => _fixing = false);
    }
  }

  void _submit() => _act(() async {
    await api.submit('lessons', _id, _it!.latest!.str('version'));
    toast('Sent for review. Three approvals publish it.');
    await _changed();
  });

  void _publish() => confirmAction(
    context,
    title: 'Publish this version now?',
    body: 'It goes live for schools at once, without waiting for three approvals. Use this for urgent fixes.',
    action: 'Publish',
    danger: false,
    run: () async {
      await api.publish('lessons', _id, _it!.latest!.str('version'));
      toast('Published. Schools get this version now.');
      await _changed();
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: () => _refresh(forgetCache: true));
    final it = _it;
    if (it == null) return const Skeleton(rows: 4, height: 64);
    final name = widget.lesson.str('name');
    if (_editing) {
      return LessonEditor(
        lesson: _id,
        initial: readLesson(it.draft?.obj('content') ?? it.liveDoc?.obj('content'), name),
        inReview: _status == 1,
        canSubmit: _may('submit for review'),
        onCancel: () {
          if (_fixing) endFix('lessons', _id);
          setState(() => (_editing = false, _fixing = false));
        },
        onSave: _save,
      );
    }
    final showPublish = _may('publish') && it.pending && _status != 3;
    final showSubmit = _may('submit for review') && it.pending && _status == 0 && !it.sentBack;
    final reviewing = canReview(widget.chain, _status, it.review);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // As the web's state bar: status on the left; edit, publish and submit on the right.
        StateBar(
          status: StatusLine(status: _status, item: it),
          actions: [
            if (_may('edit') && _status != 3) Tip(icon: Icons.edit_outlined, label: 'Write', onPressed: _busy ? null : () => _write(it)),
            if (showPublish) OutlinedButton.icon(onPressed: _busy ? null : _publish, icon: const Icon(Icons.check, size: 16), label: const Text('Publish')),
            if (showSubmit) FilledButton.icon(onPressed: _busy ? null : _submit, icon: const Icon(Icons.send_outlined, size: 16), label: const Text('Submit')),
          ],
        ),
        if (it.sentBack && _status == 0)
          SentBackNote(key: ValueKey('fix:$_id:$_fixRound'), kind: 'lessons', id: _id, chain: widget.chain, canEdit: _may('edit')),
        if (it.verdicts.isNotEmpty) ...[
          SectionTitle('Reviews of the ${_status == 1 ? 'version in review' : 'latest draft'}'),
          VerdictList(reviews: it.verdicts),
        ],
        if (reviewing) ReviewBox(kind: 'lessons', object: _id, version: it.review!.str('version'), chain: widget.chain, onDone: (_) => _changed()),
        const SizedBox(height: 16),
        if (it.latest == null)
          EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Nothing written yet',
            body: _may('edit')
                ? 'Write the lesson with the edit button. Each save is kept as a version; three reviewers approve it before schools see it.'
                : 'No version of this lesson has been saved.',
          )
        else
          _shown(it, name),
      ],
    );
  }

  Widget _shown(ItemData it, String name) {
    final both = it.draftV != null && it.live != null;
    if (both && _mode == Mode.compare) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ModeSwitch(value: _mode, onChanged: (m) => setState(() => _mode = m)),
          SideBySide(kind: 'lessons', title: name, lesson: _id, left: ('Live', it.liveDoc?.obj('content')), right: ('Latest draft', it.draft?.obj('content'))),
        ],
      );
    }
    final liveShown = _mode == Mode.live || it.draftV == null;
    final v = liveShown ? it.liveDoc : it.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (both) ModeSwitch(value: _mode, onChanged: (m) => setState(() => _mode = m)),
        if (v != null) ...[
          Text(
            '${liveShown ? 'Live version' : 'Latest draft'} · ${it.items.where((x) => x.s('version') == v.s('version')).firstOrNull?.s('author_name') ?? sourceName(v['source'])} · ${ago(v.n('created'))}',
            style: Ex.mutedSmall,
          ),
          const SizedBox(height: 12),
          // "Record voice" only on the newest version: it is the one a new version is made from.
          VoiceHooks(
            record: _may('edit') && _status != 3 && (!liveShown || it.draftV == null) ? (id) => _recordVoice(it, id) : null,
            child: ContentView(kind: 'lessons', content: v.obj('content'), title: name, lesson: _id),
          ),
        ],
      ],
    );
  }
}

// ---------- versions ----------

class VersionsTab extends StatelessWidget {
  const VersionsTab({super.key, required this.kind, required this.id, required this.title, this.qkind});
  final String kind;
  final String id;
  final String title;
  final int? qkind;
  @override
  Widget build(BuildContext context) => Loads<Json>(
    deps: id,
    load: () => api.versions(kind, id),
    loading: const Skeleton(rows: 4, height: 60),
    builder: (context, vs, reload) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Every save is kept. The live version is what schools get; a newer one waits for review.', style: Ex.mutedSmall),
        const SizedBox(height: 16),
        VersionList(
          items: vs.list('items'),
          needed: vs.n('needed'),
          onOpen: (v) => openVersion(context, kind: kind, id: id, info: v, live: vs.s('current'), title: title, qkind: qkind),
          empty: EmptyState(
            icon: Icons.history,
            title: 'No versions yet',
            body: 'Nothing has been saved for this ${kind == 'lessons' ? 'lesson' : 'question'}.',
          ),
        ),
      ],
    ),
  );
}

/// One saved version, read only: a side panel on desktop, a page on phones.
Future<void> openVersion(
  BuildContext context, {
  required String kind,
  required String id,
  required Json info,
  String? live,
  required String title,
  int? qkind,
}) {
  final lesson = MediaScope.of(context);
  return openPanel(
    context,
    wide: true,
    title: info.b('current')
        ? 'Live version'
        : info.b('in_review')
        ? 'Version in review'
        : 'Version',
    builder: (_) => MediaScope(
      lesson: lesson,
      child: VersionPanel(kind: kind, id: id, info: info, live: live, title: title, qkind: qkind),
    ),
  );
}

class VersionPanel extends StatefulWidget {
  const VersionPanel({super.key, required this.kind, required this.id, required this.info, this.live, required this.title, this.qkind});
  final String kind;
  final String id;
  final Json info;
  final String? live;
  final String title;
  final int? qkind;
  @override
  State<VersionPanel> createState() => _VersionPanelState();
}

class _VersionPanelState extends State<VersionPanel> {
  bool _compare = false;
  String get _version => widget.info.str('version');
  String? get _other => widget.live != null && widget.live != _version ? widget.live : null;

  late final Future<(Json, Json?)> _docs = () async {
    final r = await Future.wait<Json?>([
      fetchVersion(widget.kind, widget.id, _version),
      _other == null ? Future.value(null) : fetchVersion(widget.kind, widget.id, _other!),
    ]);
    return (r[0]!, r[1]);
  }();

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${info.s('author_name') ?? sourceName(info['source'])} · ${dateTime(info.n('created'))} · ${sourceName(info['source'])}',
                style: Ex.mutedSmall,
              ),
            ),
            if (_other != null)
              Tip(
                icon: _compare ? Icons.view_agenda_outlined : Icons.view_column_outlined,
                label: _compare ? 'Single' : 'Compare',
                onPressed: () => setState(() => _compare = !_compare),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (info.b('current')) const ToneChip('Live', tone: Tone.ok),
            if (info.b('in_review')) const ToneChip('In review', tone: Tone.wait),
            Text('Read only. To change it, edit the lesson: that saves a new version.', style: Ex.mutedSmall),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<(Json, Json?)>(
          future: _docs,
          builder: (context, snap) {
            if (snap.hasError) return ErrorState(error: snap.error);
            final d = snap.data;
            if (d == null) return const Skeleton(rows: 4, height: 70);
            final (v, live) = d;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_compare && live != null)
                  SideBySide(
                    kind: widget.kind,
                    title: widget.title,
                    qkind: widget.qkind,
                    left: ('Live', live.obj('content')),
                    right: ('This version', v.obj('content')),
                  )
                else
                  ContentView(kind: widget.kind, content: v.obj('content'), title: widget.title, qkind: widget.qkind),
                if (v.list('reviews').isNotEmpty) ...[const SectionTitle('Reviews of this version'), VerdictList(reviews: v.list('reviews'))],
              ],
            );
          },
        ),
      ],
    );
  }
}

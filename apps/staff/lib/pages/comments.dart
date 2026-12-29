// Comments from schools (Dec 29) and review feedback. Part of the Reviews page (reviews.dart).
// Comments: one row per lesson or question with the number of schools, filters by curriculum, subject and state,
// a Test-school mark, and the comments of a row one tap away, each with Answer, Accept, Decline and Fixed
// (for one comment or for the whole row). Feedback: what reviewers and schools said about items waiting for a fix.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_widgets.dart';
import 'reviews_pane.dart' show whereIs;
import 'schools_kit.dart' show FilterBar, SelectFilter;

const _sent = 0, _seen = 1, _accepted = 2, _fixed = 3, _declined = 4;

const commentState = <int, Label>{
  0: ('Sent', Tone.info),
  1: ('Seen', Tone.info),
  2: ('Accepted', Tone.ok),
  3: ('Fixed', Tone.ok),
  4: ('Declined', Tone.off),
};

bool get canViewComments => session.canAny('comments', 'view');
bool get _canAnswer => session.canAny('comments', 'answer');
bool get _canDecide => session.canAny('comments', 'decide');

class CommentsTab extends StatefulWidget {
  const CommentsTab({super.key});
  @override
  State<CommentsTab> createState() => _CommentsTabState();
}

class _CommentsTabState extends State<CommentsTab> {
  String _curriculum = '', _subject = '', _state = '', _test = '', _ai = '';
  // Every curriculum and subject seen so far, so a filter that is on does not empty its own list.
  final _curriculums = <String, String>{}, _subjects = <String, String>{};

  Future<List<Json>> _load() async {
    final r = await api.commentGroups(
      curriculum: _curriculum.isEmpty ? null : _curriculum,
      subject: _subject.isEmpty ? null : _subject,
      state: _state.isEmpty ? null : int.parse(_state),
      test: _test.isEmpty ? null : int.parse(_test),
      ai: _ai.isEmpty ? null : int.parse(_ai),
    );
    for (final g in r) {
      final parts = g.str('path').split(' › ');
      if (parts.isNotEmpty && g.s('curriculum') != null) _curriculums[g.str('curriculum')] = parts.first;
      if (parts.length > 2 && g.s('subject') != null) _subjects[g.str('subject')] = parts[2];
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pad = wide ? 32.0 : 16.0;
    return Loads<List<Json>>(
      deps: '$_curriculum|$_subject|$_state|$_test|$_ai',
      load: _load,
      loading: Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: const Skeleton(rows: 4, height: 80)),
      builder: (context, groups, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
          children: [
            FilterBar(
              children: [
                SelectFilter(
                  label: 'Curriculum',
                  value: _curriculum,
                  options: [('', 'All curriculums'), for (final e in _curriculums.entries) (e.key, e.value)],
                  onChanged: (v) => setState(() => _curriculum = v),
                ),
                SelectFilter(
                  label: 'Subject',
                  value: _subject,
                  options: [('', 'All subjects'), for (final e in _subjects.entries) (e.key, e.value)],
                  onChanged: (v) => setState(() => _subject = v),
                ),
                SelectFilter(
                  label: 'State',
                  value: _state,
                  options: [('', 'Any state'), for (final e in commentState.entries) ('${e.key}', e.value.$1)],
                  onChanged: (v) => setState(() => _state = v),
                ),
                SelectFilter(
                  label: 'Test',
                  value: _test,
                  options: const [('', 'All schools'), ('1', 'Test only'), ('0', 'Not Test')],
                  onChanged: (v) => setState(() => _test = v),
                ),
                SelectFilter(
                  label: 'Content',
                  value: _ai,
                  options: const [('', 'All content'), ('1', 'Checked by AI only')],
                  onChanged: (v) => setState(() => _ai = v),
                ),
              ],
            ),
            if (groups.isEmpty)
              EmptyState(icon: LucideIcons.messageSquare, title: 'No comments', body: 'What teachers in schools say about lessons and questions shows here.')
            else
              Group(children: [for (final g in groups) CommentGroup(key: ValueKey('${g.str('kind')}:${g.str('id')}'), group: g, onChanged: reload)]),
          ],
        ),
      ),
    );
  }
}

/// One lesson or question with the comments schools sent on it.
class CommentGroup extends StatefulWidget {
  const CommentGroup({super.key, required this.group, required this.onChanged});
  final Json group;
  final Future<void> Function() onChanged;
  @override
  State<CommentGroup> createState() => _CommentGroupState();
}

class _CommentGroupState extends State<CommentGroup> {
  bool _open = false;
  bool _busy = false;

  Json get g => widget.group;
  bool get _question => g.s('kind') == 'question';
  List<Json> get _all => g.list('comments');
  List<Json> _in(Set<int> states) => _all.where((c) => states.contains(c.i('state_n'))).toList();

  Future<void> _run(Future<void> Function() go, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await go();
      toast(done);
      await widget.onChanged();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _state(List<Json> cs, int state, String done) => _run(() async {
    await api.decideComments([for (final c in cs) c.str('id')], state: state);
  }, done);

  /// Answer (a reply only) or Decline (a reply and the state): the teacher reads the reply.
  Future<void> _reply(List<Json> cs, {required bool decline}) async {
    final ok = await openForm(
      context,
      title: decline ? 'Decline ${cs.length == 1 ? 'this comment' : '${cs.length} comments'}' : 'Answer ${cs.length == 1 ? 'this comment' : '${cs.length} comments'}',
      intro: decline ? 'Say why. The teacher who sent it reads this.' : 'The teacher who sent it reads your answer.',
      fields: [FieldSpec('reply', 'Reply', type: FieldType.textarea, required: true, max: 1000)],
      submit: decline ? 'Decline' : 'Answer',
      danger: decline,
      onSubmit: (v) async {
        await api.decideComments([for (final c in cs) c.str('id')], state: decline ? _declined : null, reply: v.text('reply'));
      },
    );
    if (ok) {
      toast(decline ? 'Declined' : 'Answered');
      await widget.onChanged();
    }
  }

  Future<void> _openItem() async {
    try {
      final w = await whereIs(_question ? 'questions' : 'lessons', g.str('id'));
      if (mounted) context.go(w.href);
    } catch (e) {
      toastError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final test = g.i('test');
    final states = g.obj('states') ?? const {};
    final title = _question ? 'Question in ${g.str('name')}' : g.str('name');
    final head = InkWell(
      key: Key('group:${g.str('id')}'),
      onTap: () => setState(() => _open = !_open),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToneIcon(_question ? Icons.layers_outlined : Icons.menu_book_outlined, tone: _question ? Tone.info : Tone.ok),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.35), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (g.str('stem').isNotEmpty) Text(g.str('stem'), style: Ex.text(size: 13, color: Ex.ink2), maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(g.str('path'), style: Ex.mutedSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ToneChip(plural(g.i('count'), 'comment'), tone: Tone.info),
                      ToneChip(plural(g.i('schools'), 'school'), tone: Tone.off),
                      if (test > 0) ToneChip(plural(test, 'Test school'), tone: Tone.wait),
                      if (g.b('ai_checked')) const ToneChip('On AI-checked content', tone: Tone.wait),
                      for (final e in commentState.entries)
                        if (e.key != _sent && ((states[e.value.$1.toLowerCase()] as num?) ?? 0) > 0) ToneChip('${states[e.value.$1.toLowerCase()]} ${e.value.$1.toLowerCase()}', tone: e.value.$2),
                      if (((states['sent'] as num?) ?? 0) > 0) ToneChip('${states['sent']} new', tone: Tone.wait),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 6),
              child: Icon(_open ? LucideIcons.chevronUp : Icons.expand_more, color: Ex.muted),
            ),
          ],
        ),
      ),
    );
    if (!_open) return head;
    final answerable = _in({_sent, _seen, _accepted, _declined});
    final acceptable = _in({_sent, _seen});
    final declinable = _in({_sent, _seen, _accepted});
    final fixable = _in({_accepted});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('All ${g.i('count')}:', style: Ex.mutedSmall),
              if (_canAnswer && answerable.isNotEmpty) _Act('Answer', key: const Key('groupAnswer'), onTap: _busy ? null : () => _reply(answerable, decline: false)),
              if (_canDecide && acceptable.isNotEmpty) _Act('Accept', key: const Key('groupAccept'), onTap: _busy ? null : () => _state(acceptable, _accepted, 'Accepted')),
              if (_canDecide && _canAnswer && declinable.isNotEmpty) _Act('Decline', key: const Key('groupDecline'), onTap: _busy ? null : () => _reply(declinable, decline: true), danger: true),
              if (_canDecide && fixable.isNotEmpty) _Act('Fixed', key: const Key('groupFixed'), onTap: _busy ? null : () => _state(fixable, _fixed, 'Marked fixed')),
              _Act('Open', onTap: _openItem),
            ],
          ),
        ),
        for (final c in _all)
          _CommentRow(
            key: ValueKey(c.str('id')),
            comment: c,
            busy: _busy,
            onAnswer: () => _reply([c], decline: false),
            onAccept: () => _state([c], _accepted, 'Accepted'),
            onDecline: () => _reply([c], decline: true),
            onFixed: () => _state([c], _fixed, 'Marked fixed'),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Act extends StatelessWidget {
  const _Act(this.text, {super.key, required this.onTap, this.danger = false});
  final String text;
  final VoidCallback? onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      visualDensity: VisualDensity.compact,
      foregroundColor: danger ? Ex.redInk : null,
    ),
    child: Text(text),
  );
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({super.key, required this.comment, required this.busy, required this.onAnswer, required this.onAccept, required this.onDecline, required this.onFixed});
  final Json comment;
  final bool busy;
  final VoidCallback onAnswer, onAccept, onDecline, onFixed;

  @override
  Widget build(BuildContext context) {
    final c = comment;
    final st = c.i('state_n');
    final part = c.s('part');
    final reply = c.s('reply');
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Ex.paper, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ToneChip(_cap(c.str('reason')), tone: Tone.wait),
              if (part != null && part.isNotEmpty) ToneChip('Part $part', tone: Tone.off),
              ToneChip(commentState[st]?.$1 ?? c.str('state'), tone: commentState[st]?.$2 ?? Tone.off),
              if (c.b('test')) const TestBadge(),
              if (c.b('ai_checked')) const ToneChip('On AI-checked content', tone: Tone.wait),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(c.str('text'), style: Ex.text(size: 14, height: 1.45)),
          const SizedBox(height: 4),
          Text('${c.str('school_name')} · ${c.s('sender') ?? 'a teacher'} · ${ago(c.n('created'))}', style: Ex.mutedSmall),
          if (reply != null && reply.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Ex.line)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Our reply${c.n('replied_at') == null ? '' : ' · ${ago(c.n('replied_at'))}'}', style: Ex.mutedSmall),
                  const SizedBox(height: 2),
                  Text(reply, style: Ex.text(size: 14, height: 1.45)),
                ],
              ),
            ),
          ],
          if (st != _fixed) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_canAnswer) _Act('Answer', key: Key('answer:${c.str('id')}'), onTap: busy ? null : onAnswer),
                if (_canDecide && (st == _sent || st == _seen)) _Act('Accept', key: Key('accept:${c.str('id')}'), onTap: busy ? null : onAccept),
                if (_canDecide && _canAnswer && st != _declined) _Act('Decline', key: Key('decline:${c.str('id')}'), onTap: busy ? null : onDecline, danger: true),
                if (_canDecide && st == _accepted) _Act('Fixed', key: Key('fixed:${c.str('id')}'), onTap: busy ? null : onFixed),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

// ---------- review feedback ----------

/// Lessons and questions waiting for a fix: what reviewers said, and what schools said (accepted comments).
class FeedbackTab extends StatelessWidget {
  const FeedbackTab({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pad = wide ? 32.0 : 16.0;
    return Loads<List<Json>>(
      load: api.reviewFeedback,
      loading: Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: const Skeleton(rows: 4, height: 80)),
      builder: (context, items, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
          children: [
            if (items.isEmpty)
              const EmptyState(icon: Icons.check, title: 'Nothing waiting for a fix', body: 'Items sent back by reviewers, or with comments from schools you accepted, show here.')
            else
              Group(children: [for (final x in items) FeedbackItem(key: ValueKey('${x.str('kind')}:${x.str('id')}'), item: x)]),
          ],
        ),
      ),
    );
  }
}

class FeedbackItem extends StatelessWidget {
  const FeedbackItem({super.key, required this.item});
  final Json item;

  @override
  Widget build(BuildContext context) {
    final x = item;
    final q = x.s('kind') == 'questions';
    final reviews = x.list('reviews');
    final school = x.list('school_comments');
    final ai = x.s('source') == 'ai';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ToneIcon(q ? Icons.layers_outlined : Icons.menu_book_outlined, tone: q ? Tone.info : Tone.ok),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q ? 'Question in ${x.str('name')}' : x.str('name'), style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.35)),
                    if (x.str('stem').isNotEmpty) Text(x.str('stem'), style: Ex.text(size: 13, color: Ex.ink2), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(x.str('path'), style: Ex.mutedSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (ai) const ToneChip('Written by AI', tone: Tone.info),
                        if (reviews.isNotEmpty) ToneChip('Sent back by reviewers', tone: Tone.wait),
                        if (school.isNotEmpty) ToneChip(plural(school.length, 'comment from a school', 'comments from schools'), tone: Tone.info),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (reviews.isNotEmpty) ...[const SizedBox(height: 8), VerdictList(reviews: reviews)],
          if (school.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Written by people outside Eduxal', key: const Key('outsideLabel'), style: Ex.text(size: 13, weight: FontWeight.w700, color: Ex.muted)),
            const SizedBox(height: 6),
            for (final c in school)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Ex.paper, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        ToneChip(_cap(c.str('reason')), tone: Tone.wait),
                        if ((c.s('part') ?? '').isNotEmpty) ToneChip('Part ${c.str('part')}', tone: Tone.off),
                        if (c.b('test')) const TestBadge(),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SelectableText(c.str('text'), style: Ex.text(size: 14, height: 1.45)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

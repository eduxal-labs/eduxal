// One queued version under review: its content next to the live version, earlier verdicts and the
// review box. Part of the Reviews page (reviews.dart).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_widgets.dart';

typedef Where = ({List<Place> chain, String href, String lesson, Json? qrow});

/// The chain of an item from its path (a question's own path is root first and named, so one request),
/// and a link to it in the curriculum.
Future<Where> whereIs(String kind, String id) async {
  final qrow = kind == 'questions' ? await api.question(id) : null;
  final path = (qrow ?? await api.node('lessons', id)).list('path').where((p) => levelScopes.contains(p.i('scope'))).toList();
  final chain = <Place>[for (final p in path) (scope: p.i('scope'), object: p.str('object')), if (kind == 'questions') (scope: 8, object: id)];
  final href = '/curriculum/${path.map((p) => p.str('object')).join('/')}${kind == 'questions' ? '?tab=questions&q=$id' : ''}';
  return (chain: chain, href: href, lesson: qrow?.s('lesson') ?? id, qrow: qrow);
}

class _Loaded {
  _Loaded(this.where, this.vs, this.ver, this.liveDoc, this.hold, this.full);
  final Where where;

  /// The caller's review place (kept 24 hours, renewed on each open), or null.
  final Json? hold;

  /// Who holds the three places when none is left for the caller.
  final List<Json>? full;
  final Json vs;
  final Json ver;
  final Json? liveDoc;
}

class ReviewPane extends StatefulWidget {
  const ReviewPane({super.key, required this.item, required this.onBack, required this.onDone, this.onHeld, this.onLeft});

  /// Queue item: { kind, id, name, stem, path, curriculum, version, submitted, approvals, needed }
  final Json item;
  final VoidCallback onBack;
  final VoidCallback onDone;

  /// A place was taken (the queue shows it as yours) / given back (back to the queue, which still lists it).
  final VoidCallback? onHeld;
  final VoidCallback? onLeft;
  @override
  State<ReviewPane> createState() => _ReviewPaneState();
}

class _ReviewPaneState extends State<ReviewPane> {
  bool _compare = true;
  late final Future<_Loaded> _data = _load();

  String get _kind => widget.item.str('kind');
  String get _id => widget.item.str('id');
  String get _version => widget.item.str('version');

  Future<_Loaded> _load() async {
    final r = await Future.wait<Object>([whereIs(_kind, _id), api.versions(_kind, _id), fetchVersion(_kind, _id, _version)]);
    final vs = r[1] as Json;
    final live = vs.s('current');
    final liveDoc = live != null && live != _version ? await fetchVersion(_kind, _id, live) : null;
    Json? hold;
    List<Json>? full;
    if (canReview((r[0] as Where).chain, 1, r[2] as Json)) {
      try {
        hold = await api.hold(_kind, _id, 0);
        if (widget.item['held'] != true) WidgetsBinding.instance.addPostFrameCallback((_) => widget.onHeld?.call());
      } on ApiError catch (e) {
        if (e.code != 'full') rethrow;
        full = listOf(e.data['holders']);
      }
    }
    return _Loaded(r[0] as Where, vs, r[2] as Json, liveDoc, hold, full);
  }

  bool _leaving = false;

  /// Backing out without a verdict frees the place for someone else.
  Future<void> _leave() async {
    setState(() => _leaving = true);
    try {
      await api.release(_kind, _id, 0);
      toast('Place freed');
      (widget.onLeft ?? widget.onDone)();
    } catch (e) {
      toast(errorText(e), bad: true);
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Loaded>(
    future: _data,
    builder: (context, snap) {
      final d = snap.data;
      final wide = isWide(context);
      // As the web's .rv-pane: a header (tk-head + tk-meta, line under), the body on paper, the decision bar under it.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Ex.white,
              border: Border(bottom: BorderSide(color: Ex.line)),
            ),
            padding: EdgeInsets.fromLTRB(wide ? 18 : 10, wide ? 14 : 8, wide ? 18 : 14, wide ? 12 : 10),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _head(d),
                  const SizedBox(height: 10),
                  Padding(
                    padding: EdgeInsets.only(left: wide ? 0 : 4),
                    child: _meta(d),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: Ex.paper,
              child: ListView(
                padding: EdgeInsets.all(wide ? 16 : 12).copyWith(left: wide ? 18 : 12, right: wide ? 18 : 12),
                children: [if (snap.hasError) ErrorState(error: snap.error) else if (d == null) const Skeleton(rows: 4, height: 70) else ..._content(d)],
              ),
            ),
          ),
          _decide(d, snap.hasError),
        ],
      );
    },
  );

  Widget _head(_Loaded? d) {
    final x = widget.item;
    final hasLive = d?.liveDoc != null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isWide(context)) ...[BackSquare(tooltip: 'Back to the queue', onPressed: widget.onBack), const SizedBox(width: 10)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _kind == 'questions' ? 'Question in ${x.str('name')}' : x.str('name'),
                style: Ex.heading(size: 19, weight: FontWeight.w800),
                maxLines: isWide(context) ? 1 : null,
                overflow: isWide(context) ? TextOverflow.ellipsis : null,
              ),
              const SizedBox(height: 2),
              Text(x.str('path'), style: Ex.mutedSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        if (hasLive) ...[
          Tip(icon: LucideIcons.columns2, label: _compare ? 'Single' : 'Compare', size: 18, onPressed: () => setState(() => _compare = !_compare)),
          const SizedBox(width: 6),
        ],
        if (d?.hold != null) ...[
          Tip(icon: LucideIcons.lockOpen, label: 'Leave', hint: 'Leave this review', size: 18, onPressed: _leaving ? null : _leave),
          const SizedBox(width: 6),
        ],
        if (d != null) Tip(icon: Icons.arrow_forward, label: 'Open', size: 18, onPressed: () => context.go(d.where.href)),
      ],
    );
  }

  Widget _meta(_Loaded? d) {
    final x = widget.item;
    final info = d?.vs.list('items').where((v) => v.s('version') == _version).firstOrNull;
    final q = d?.where.qrow;
    final ai = info != null && (info['source'] == 'ai' || info['source'] == 1);
    final by = info == null
        ? '…'
        : ai
        ? (info.s('author_name') == null ? 'Claude (AI)' : '${info.s('author_name')} with Claude (AI)')
        : info.s('author_name') ?? sourceName(info['source']);
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ToneChip(_kind == 'lessons' ? 'Lesson' : 'Question', tone: _kind == 'lessons' ? Tone.ok : Tone.info),
        if (q != null) ...[
          StatusChip(label(questionKind, q.i('kind'))),
          Text('${marksText(q.i('marks'))} · difficulty ${q.i('difficulty')}/5', style: Ex.text(size: 13)),
        ],
        Approvals(count: x.i('approvals'), needed: x.n('needed')),
        Text('by $by · submitted ${ago(x.n('submitted'))}', style: Ex.mutedSmall),
        if (d != null && d.liveDoc == null) Text('First version: nothing is live yet', style: Ex.mutedSmall),
        if (d?.hold != null) Text('Your place is kept until ${dateTime(d!.hold!.n('expires'))}', style: Ex.mutedSmall),
      ],
    );
  }

  List<Widget> _content(_Loaded d) {
    final title = _kind == 'lessons' ? widget.item.str('name') : null;
    final q = d.where.qrow;
    final reviews = d.ver.list('reviews');
    final lesson = _kind == 'lessons' ? _id : (q?.s('lesson') ?? d.where.chain.where((p) => p.scope == 7).firstOrNull?.object);
    return [
      if (_compare && d.liveDoc != null)
        SideBySide(
          kind: _kind,
          title: title,
          lesson: lesson,
          qkind: q?.n('kind'),
          left: ('Live now', d.liveDoc!.obj('content')),
          right: ('For review', d.ver.obj('content')),
        )
      else
        ContentView(kind: _kind, content: d.ver.obj('content'), title: title, lesson: lesson, qkind: q?.n('kind'), marks: q?.n('marks')),
      if (reviews.isNotEmpty) ...[const SectionTitle('Reviews so far'), VerdictList(reviews: reviews)],
    ];
  }

  Widget _decide(_Loaded? d, bool failed) {
    if (failed) return const SizedBox.shrink();
    if (d == null) return const _Closed(Icons.schedule, 'Loading…');
    if (!canReview(d.where.chain, 1, d.ver)) return const _Closed(Icons.info_outline, 'You cannot review this version.');
    final full = d.full;
    if (full != null) return _Closed(LucideIcons.users, 'Three reviewers are on this already${full.isEmpty ? '' : ': ${holderNames(full)}'}.');
    return Container(
      // The web's .rv-decide: a white bar with a line above.
      padding: isWide(context) ? const EdgeInsets.fromLTRB(14, 10, 14, 12) : const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Ex.white,
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      child: SafeArea(
        top: false,
        child: ReviewBox(kind: _kind, object: _id, version: _version, chain: d.where.chain, bare: true, onDone: (_) => widget.onDone()),
      ),
    );
  }
}

class _Closed extends StatelessWidget {
  const _Closed(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Ex.paper2, borderRadius: BorderRadius.circular(12)),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Ex.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Ex.text(size: 14, color: Ex.muted)),
        ),
      ],
    ),
  );
}

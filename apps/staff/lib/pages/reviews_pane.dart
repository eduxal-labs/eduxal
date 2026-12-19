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
  _Loaded(this.where, this.vs, this.ver, this.liveDoc);
  final Where where;
  final Json vs;
  final Json ver;
  final Json? liveDoc;
}

class ReviewPane extends StatefulWidget {
  const ReviewPane({super.key, required this.item, required this.onBack, required this.onDone});

  /// Queue item: { kind, id, name, stem, path, curriculum, version, submitted, approvals, needed }
  final Json item;
  final VoidCallback onBack;
  final VoidCallback onDone;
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
    return _Loaded(r[0] as Where, vs, r[2] as Json, liveDoc);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Loaded>(
    future: _data,
    builder: (context, snap) {
      final d = snap.data;
      final wide = isWide(context);
      final body = <Widget>[
        _head(d),
        const SizedBox(height: 10),
        _meta(d),
        const Divider(height: 28),
        if (snap.hasError) ErrorState(error: snap.error) else if (d == null) const Skeleton(rows: 4, height: 70) else ..._content(d),
      ];
      final decide = _decide(d, snap.hasError);
      if (!wide) {
        return SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [...body, decide]),
        );
      }
      // Desktop: the decision stays in view under the content.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 32, 16), children: body),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(24, 0, 32, 12), child: decide),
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
        if (!isWide(context)) IconButton(tooltip: 'Back to the queue', onPressed: widget.onBack, icon: const Icon(Icons.arrow_back)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_kind == 'questions' ? 'Question in ${x.str('name')}' : x.str('name'), style: Ex.heading(size: 20, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(x.str('path'), style: Ex.mutedSmall),
            ],
          ),
        ),
        if (hasLive) ...[
          Tip(
            icon: _compare ? Icons.view_agenda_outlined : Icons.view_column_outlined,
            label: _compare ? 'Show the new version only' : 'Side by side with live',
            size: 18,
            onPressed: () => setState(() => _compare = !_compare),
          ),
          const SizedBox(width: 6),
        ],
        if (d != null) Tip(icon: Icons.arrow_forward, label: 'Open in Curriculum', size: 18, onPressed: () => context.go(d.where.href)),
      ],
    );
  }

  Widget _meta(_Loaded? d) {
    final x = widget.item;
    final info = d?.vs.list('items').where((v) => v.s('version') == _version).firstOrNull;
    final q = d?.where.qrow;
    final by = info?.s('author_name') ?? (info != null ? sourceName(info['source']) : '…');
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
      ],
    );
  }

  List<Widget> _content(_Loaded d) {
    final title = _kind == 'lessons' ? widget.item.str('name') : null;
    final q = d.where.qrow;
    final reviews = d.ver.list('reviews');
    return [
      if (_compare && d.liveDoc != null)
        SideBySide(kind: _kind, title: title, qkind: q?.n('kind'), left: ('Live now', d.liveDoc!.obj('content')), right: ('For review', d.ver.obj('content')))
      else
        ContentView(kind: _kind, content: d.ver.obj('content'), title: title, qkind: q?.n('kind'), marks: q?.n('marks')),
      if (reviews.isNotEmpty) ...[const SectionTitle('Reviews so far'), VerdictList(reviews: reviews)],
    ];
  }

  Widget _decide(_Loaded? d, bool failed) {
    if (failed) return const SizedBox.shrink();
    if (d == null) return const _Closed(Icons.schedule, 'Loading…');
    if (!canReview(d.where.chain, 1, d.ver)) return const _Closed(Icons.info_outline, 'You cannot review this version.');
    return ReviewBox(kind: _kind, object: _id, version: _version, chain: d.where.chain, onDone: (_) => widget.onDone());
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

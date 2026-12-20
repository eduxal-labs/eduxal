// Reviews (mirrors dashboard/src/pages/Reviews.tsx): the queue of lesson and question versions waiting for
// the caller's verdict (on their scopes, never their own work, nothing they reviewed already), what they
// reviewed before, and the monthly leaderboard per curriculum. Three approvals publish a version; changes
// or reject send it back. Desktop: the queue and the open item side by side. Phones: one at a time.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../nav.dart';
import '../route_args.dart';
import '../session.dart';
import 'content_widgets.dart';
import 'reviews_board.dart';
import 'reviews_pane.dart';

const _tabs = ['queue', 'mine', 'board'];

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  int? _count;

  bool get _canQueue => session.canAny('reviews', 'approve') || session.canAny('reviews', 'request changes') || session.canAny('reviews', 'reject');
  bool get _canBoard => session.canAny('tallies', 'view own curriculum leaderboard') || session.canAny('tallies', 'view all');

  String get _tab {
    final t = widget.args.q('tab');
    if (_tabs.contains(t)) return t!;
    return session.canAny('reviews', 'approve') ? 'queue' : 'mine';
  }

  @override
  Widget build(BuildContext context) => SessionBuilder(
    builder: (context) {
      final wide = isWide(context);
      final tab = _tab;
      final kind = widget.args.p('kind'), id = widget.args.p('id');
      final open = tab == 'queue' && _canQueue && kind != null && id != null;
      final head = Padding(
        padding: EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 16, wide ? 32 : 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHead(title: 'Reviews', sub: 'Every lesson and question version needs three approvals from reviewers before schools get it.'),
            FilterTabs<String>(
              value: tab,
              options: [
                if (_canQueue) ('queue', 'Waiting for you', _count == null ? null : n(_count!)),
                ('mine', 'My reviews', null),
                if (_canBoard) ('board', 'Leaderboard', null),
              ],
              onChanged: (v) => setQuery(context, {'tab': v == 'queue' ? null : v}),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
      final body = switch (tab) {
        'queue' when _canQueue => ReviewQueue(kind: kind, id: id, onCount: (c) => _count == c ? null : setState(() => _count = c)),
        'mine' => const MyReviews(),
        'board' when _canBoard => Leaderboard(args: widget.args),
        _ => const SizedBox.shrink(),
      };
      // Phones: an open review takes the whole page. The body keeps its place so the queue keeps its state.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide || !open) head,
          Expanded(key: const ValueKey('body'), child: body),
        ],
      );
    },
  );
}

// ---------- queue ----------

class ReviewQueue extends StatefulWidget {
  const ReviewQueue({super.key, this.kind, this.id, required this.onCount});
  final String? kind;
  final String? id;
  final ValueChanged<int> onCount;
  @override
  State<ReviewQueue> createState() => _ReviewQueueState();
}

class _ReviewQueueState extends State<ReviewQueue> {
  List<Json>? _items;
  Object? _error;
  String _kind = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.reviewQueue();
      if (!mounted) return;
      setState(() {
        _items = r;
        _error = null;
      });
      widget.onCount(r.length);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<Json> get _shown =>
      (_items ?? const <Json>[]).where((x) => _kind.isEmpty || x.str('kind') == _kind).toList()..sort((a, b) => a.i('submitted').compareTo(b.i('submitted')));

  Json? get _selected => widget.id == null ? null : _items?.where((x) => x.str('id') == widget.id && x.str('kind') == widget.kind).firstOrNull;

  void _open(Json x) => context.go('/reviews/${x.str('kind')}/${x.str('id')}');
  void _back() => context.go(trailBack() ?? '/reviews');

  /// After a verdict: drop it, and on desktop move to the next one.
  void _done(Json x) {
    final list = _shown;
    final i = list.indexWhere((y) => y.str('id') == x.str('id') && y.str('kind') == x.str('kind'));
    final next = i >= 0 && i + 1 < list.length ? list[i + 1] : list.where((y) => y != x).firstOrNull;
    setState(() => _items = _items?.where((y) => !(y.str('id') == x.str('id') && y.str('kind') == x.str('kind'))).toList());
    widget.onCount(_items?.length ?? 0);
    if (next != null && isWide(context)) {
      _open(next);
    } else {
      _back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final open = widget.id != null && widget.kind != null;
    if (!wide && open) return _pane();
    // As the web: a kind switch and Refresh above one bordered box holding the queue and the pane.
    final filters = Row(
      children: [
        _SegSwitch(value: _kind, options: const [('', 'All'), ('lessons', 'Lessons'), ('questions', 'Questions')], onChanged: (v) => setState(() => _kind = v)),
        const Spacer(),
        Tip(icon: Icons.refresh, label: 'Refresh', onPressed: _load),
      ],
    );
    if (!wide) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            filters,
            const SizedBox(height: 12),
            const Divider(),
            Expanded(child: _list()),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          filters,
          const SizedBox(height: 18),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Ex.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Ex.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 420,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: Ex.line)),
                    ),
                    child: _list(),
                  ),
                  Expanded(
                    child: ColoredBox(color: Ex.white, child: _pane()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list() {
    if (_error != null && _items == null) return ErrorState(error: _error, retry: _load);
    final items = _items;
    if (items == null) return const Skeleton(rows: 5, height: 76);
    final shown = _shown;
    if (shown.isEmpty) {
      // At the top of the list, as on the web (a scroll view lets EmptyState take only its own height).
      return const SingleChildScrollView(
        child: EmptyState(
          icon: Icons.rate_review_outlined,
          title: 'Nothing waiting for you',
          body: 'Lessons and questions submitted on the curriculums you review show here. Your own work goes to other reviewers.',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Group(children: [for (final x in shown) _row(x)]),
        ],
      ),
    );
  }

  Widget _row(Json x) {
    final lesson = x.str('kind') == 'lessons';
    return LineTile(
      selected: widget.id == x.str('id'),
      onTap: () => _open(x),
      leading: ToneIcon(lesson ? Icons.menu_book_outlined : Icons.layers_outlined, tone: lesson ? Tone.ok : Tone.info),
      title: Row(
        children: [
          Expanded(child: Text(lesson ? x.str('name') : 'Question · ${x.str('name')}', maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(ago(x.n('submitted')), style: Ex.mutedSmall),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (x.str('stem').isNotEmpty) Text(x.str('stem'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13)),
          Text(x.str('path'), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Approvals(count: x.i('approvals'), needed: x.n('needed')),
        ],
      ),
    );
  }

  Widget _pane() {
    if (widget.id == null || widget.kind == null) {
      return const EmptyState(
        icon: Icons.rate_review_outlined,
        title: 'Pick something to review',
        body: 'Its content shows here next to the live version, with your decision below.',
      );
    }
    final x = _selected;
    if (x == null) {
      if (_items == null) return const Padding(padding: EdgeInsets.all(20), child: Skeleton(rows: 4, height: 70));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: IconButton(tooltip: 'Back to the queue', onPressed: _back, icon: const Icon(LucideIcons.chevronLeft, size: 22)),
          ),
          const Expanded(
            child: EmptyState(icon: Icons.check, title: 'Not in your queue', body: 'It was decided, you reviewed it already, or it is not yours to review.'),
          ),
        ],
      );
    }
    return ReviewPane(key: ValueKey('${x.str('kind')}:${x.str('id')}:${x.str('version')}'), item: x, onBack: _back, onDone: () => _done(x));
  }
}

/// The web's .seg-switch: a grey pill with the chosen option as a white pill.
class _SegSwitch extends StatelessWidget {
  const _SegSwitch({required this.value, required this.options, required this.onChanged});
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        for (final (v, l) in options)
          Semantics(
            selected: v == value,
            button: true,
            child: GestureDetector(
              onTap: () => onChanged(v),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 32),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == value ? Ex.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: v == value ? [BoxShadow(color: Ex.ink.withValues(alpha: 0.14), blurRadius: 3, offset: const Offset(0, 1))] : null,
                  ),
                  child: Text(
                    l,
                    style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v == value ? Ex.ink : Ex.muted),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

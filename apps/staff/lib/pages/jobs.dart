// AI runs (/ai, /ai/<id>): every lesson check, question check and marking trial on the Gemini Decisions
// API, with what they cost. Totals cover every run matching the filters; the list pages newest first and
// filters by status, kind and lesson (?status=failed&kind=1&lesson=<id>). Runs still queued or running
// are polled every 3 seconds while on screen.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../route_args.dart';
import 'billing_kit.dart';
import 'jobs_widgets.dart';

const _tabs = ['all', 'running', 'queued', 'done', 'failed'];
const _tabStatus = <String, int?>{'all': null, 'queued': 0, 'running': 1, 'done': 2, 'failed': 3};
const _tabLabel = <String, String>{'all': 'All', 'queued': 'Queued', 'running': 'Running', 'done': 'Done', 'failed': 'Failed'};
const _empty = <String, String>{
  'all': 'No AI runs yet',
  'queued': 'Nothing queued',
  'running': 'Nothing running',
  'done': 'No finished runs',
  'failed': 'No failed runs',
};

class JobsPage extends StatefulWidget {
  const JobsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  List<Json> _items = [];
  String? _next;
  Json? _totals;
  bool _loading = true;
  bool _more = false;
  Object? _error;

  /// The lesson filter's name, from rows seen.
  String? _lessonName;
  int _seq = 0;
  bool _polling = false;
  late final Timer _livePoll, _listPoll;

  RouteArgs get _a => widget.args;
  String get _tab => _tabs.contains(_a.q('status')) ? _a.q('status')! : 'all';
  int? get _kind => int.tryParse(_a.q('kind') ?? '');
  String? get _lesson => (_a.q('lesson') ?? '').isEmpty ? null : _a.q('lesson');
  static String _keyOf(RouteArgs a) => '${a.q('status')}|${a.q('kind')}|${a.q('lesson')}';

  @override
  void initState() {
    super.initState();
    _load();
    // Running rows update every 3 s; once one finishes the list and totals reload. New runs show within 30 s.
    _livePoll = every(const Duration(seconds: 3), _refreshLive);
    _listPoll = every(const Duration(seconds: 30), () => _load(quiet: true));
  }

  @override
  void didUpdateWidget(covariant JobsPage old) {
    super.didUpdateWidget(old);
    if (_keyOf(old.args) != _keyOf(widget.args)) _load();
  }

  @override
  void dispose() {
    _livePoll.cancel();
    _listPoll.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    final mine = ++_seq;
    final lesson = _lesson;
    if (!quiet) setState(() => (_loading = true, _error = null));
    try {
      final limit = quiet ? _items.length.clamp(50, 200) : 50;
      final r = await api.jobs(status: _tabStatus[_tab], kind: _kind, lesson: lesson, limit: limit);
      if (!mounted || mine != _seq) return;
      final items = r.list('items');
      setState(() {
        _items = items;
        _next = r.s('next');
        _totals = r.obj('totals');
        if (lesson != null && items.isNotEmpty) _lessonName = items.first.str('lesson_name');
        _error = null;
      });
    } catch (e) {
      if (mounted && mine == _seq && !quiet) setState(() => _error = e);
    } finally {
      if (mounted && mine == _seq) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final cursor = _next, mine = _seq;
    if (cursor == null || _more) return;
    setState(() => _more = true);
    try {
      final r = await api.jobs(status: _tabStatus[_tab], kind: _kind, lesson: _lesson, limit: 50, before: cursor);
      if (!mounted || mine != _seq) return;
      final have = {for (final x in _items) x['id']};
      setState(() {
        _items = [..._items, ...r.list('items').where((x) => !have.contains(x['id']))];
        _next = r.s('next');
        _totals = r.obj('totals');
      });
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  Future<void> _refreshLive() async {
    if (_polling) return;
    _polling = true;
    try {
      final done = await refreshLiveRuns(_items, (fresh) {
        if (mounted) setState(() => _items = [for (final j in _items) fresh[j.str('id')] ?? j]);
      });
      if (done) _load(quiet: true);
    } catch (_) {
      // the next tick tries again
    } finally {
      _polling = false;
    }
  }

  void _go(Map<String, String?> changes) => context.go(withQuery(GoRouterState.of(context).uri.path, _a.query, changes));
  void _open(String id) => context.go(withQuery('/ai/$id', _a.query));
  void _close() => context.go(withQuery('/ai', _a.query));

  @override
  Widget build(BuildContext context) {
    final filtered = _kind != null || _lesson != null;
    final tab = _tab;
    final id = _a.p('id');

    final list = <Widget>[
      const PageHead(
        title: 'AI runs',
        sub: 'Lesson checks, question checks and marking trials on Gemini (gemini-decision-2). Only input tokens are billed, at \$0.10 per million.',
      ),
      _Totals(totals: _totals),
      const SizedBox(height: 18),
      FilterTabs<String>(value: tab, options: [for (final t in _tabs) (t, _tabLabel[t]!, null)], onChanged: (v) => _go({'status': v == 'all' ? null : v})),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String>(
              key: ValueKey('kind-$_kind'),
              initialValue: _kind == null ? '' : '$_kind',
              isDense: true,
              // As the web's select: 42 high, plain text, a small chevron.
              icon: const Icon(LucideIcons.chevronDown, size: 16, color: Ex.muted),
              style: Ex.text(size: 15),
              decoration: const InputDecoration(isDense: true, hintText: 'Kind', contentPadding: EdgeInsets.fromLTRB(12, 11, 10, 11)),
              items: [
                const DropdownMenuItem(value: '', child: Text('Every kind')),
                for (final k in [0, 1, 2]) DropdownMenuItem(value: '$k', child: Text(jobKind[k]!.$1)),
              ],
              onChanged: (v) => _go({'kind': v}),
            ),
          ),
          if (_lesson != null)
            InputChip(
              avatar: const Icon(Icons.menu_book_outlined, size: 16),
              label: Text(_lessonName ?? 'One lesson'),
              deleteButtonTooltipMessage: 'Show every lesson',
              onDeleted: () => _go({'lesson': null}),
            )
          else
            Text('Open a run to filter by its lesson.', style: Ex.mutedSmall),
        ],
      ),
      const SizedBox(height: 16),
      if (_error != null)
        ErrorState(error: _error, retry: _load)
      else if (_loading)
        const Skeleton(rows: 6, height: 64)
      else if (_items.isEmpty)
        EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: filtered ? 'Nothing matches' : _empty[tab]!,
          body: filtered
              ? 'Try other filters.'
              : tab == 'all'
              ? 'Start a check from a lesson page, or try marking from a question.'
              : null,
        )
      else ...[
        Group(
          children: [for (final j in _items) JobRow(job: j, selected: id == j.str('id'), onTap: () => _open(j.str('id')))],
        ),
        if (_next != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(
              child: OutlinedButton(onPressed: _more ? null : _loadMore, child: Text(_more ? 'Loading…' : 'Show more')),
            ),
          ),
        if (tab == 'failed' && _items.any((j) => j.s('error') == 'cancelled'))
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                const ToneChip('Cancelled'),
                Text('runs are listed with the failed ones.', style: Ex.mutedSmall),
              ],
            ),
          ),
      ],
    ];

    return DetailSplit(
      list: list,
      detailTitle: 'AI run',
      onClose: _close,
      detail: id == null
          ? null
          : JobDetailView(
              key: ValueKey(id),
              id: id,
              onChanged: (j) => setState(() => _items = [for (final x in _items) x['id'] == j['id'] ? j : x]),
              onRetried: (j) {
                setState(() => _items = [j, ..._items.where((x) => x['id'] != j['id'])]);
                _load(quiet: true);
                _open(j.str('id'));
              },
            ),
    );
  }
}

/// Runs, input tokens and cost of every run matching the filters.
class _Totals extends StatelessWidget {
  const _Totals({required this.totals});
  final Json? totals;
  @override
  Widget build(BuildContext context) {
    final t = totals;
    final kpis = [
      ('Runs', t == null ? null : n(t.i('runs')), 'matching filters'),
      ('Input tokens', t == null ? null : n(t.i('input')), 'output is free'),
      ('Cost', t == null ? null : usd(t.i('cost')), 'USD, matching filters'),
    ];
    // As the web's .kpis.ai-kpis: three cells in one strip between two lines, a thin line between cells.
    return LayoutBuilder(
      builder: (context, box) {
        final phone = box.maxWidth < 560;
        final w = box.maxWidth / 3;
        return Container(
          decoration: const BoxDecoration(
            border: Border.symmetric(horizontal: BorderSide(color: Ex.line)),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, k) in kpis.indexed)
                  Container(
                    width: w,
                    constraints: BoxConstraints(minHeight: phone ? 88 : 96),
                    padding: EdgeInsets.fromLTRB(i == 0 ? 0 : (phone ? 12 : 16), phone ? 14 : 16, phone ? 12 : 16, phone ? 14 : 16),
                    decoration: BoxDecoration(
                      border: Border(left: i == 0 ? BorderSide.none : const BorderSide(color: Ex.line2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          k.$1,
                          style: Ex.text(size: 13, color: Ex.muted, weight: FontWeight.w500),
                        ),
                        k.$2 == null
                            ? const SizedBox(width: 90, child: Skeleton(rows: 1, height: 34))
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  k.$2!,
                                  style: Ex.heading(size: phone ? 24 : 30, weight: FontWeight.w800),
                                ),
                              ),
                        Text(k.$3, style: Ex.text(size: 12.5, color: Ex.muted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

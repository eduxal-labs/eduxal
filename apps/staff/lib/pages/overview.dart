// Overview: totals from GET /system/counts, what needs attention, and the caller's own access.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../route_args.dart';
import '../session.dart';

class _Need {
  const _Need(this.icon, this.title, this.meta, this.path, this.tone);
  final IconData icon;
  final String title;
  final String meta;
  final String path;
  final Tone tone;
}

/// Everything the overview reads, loaded in parallel; a part the caller may not read stays null.
class _Data {
  Json? counts;
  bool countsFailed = false;
  List<Json>? staff, suspensions, roles, overdue, queue, failedRuns, applied, interviews;
  List<Json>? openTickets;
  bool moreTickets = false;
}

Future<T?> _maybe<T>(bool allowed, Future<T> Function() f) async {
  if (!allowed) return null;
  try {
    return await f();
  } catch (_) {
    return null;
  }
}

Future<_Data> _load() async {
  final d = _Data();
  bool c(String r, String a) => session.canAny(r, a);
  final week = DateTime.now().millisecondsSinceEpoch + 7 * 864e5.toInt();
  await Future.wait([
    api.counts().then<void>(
      (v) => d.counts = v,
      onError: (_) {
        d.countsFailed = true;
      },
    ),
    _maybe(c('staff', 'list'), api.staff).then((v) => d.staff = v),
    _maybe(c('suspensions', 'list'), api.suspensions).then((v) => d.suspensions = v),
    _maybe(c('tickets', 'list'), () => api.tickets(status: 0, limit: 200)).then((v) {
      d.openTickets = v?.list('items');
      d.moreTickets = v?['next'] != null;
    }),
    _maybe(c('roles', 'list'), api.roles).then((v) => d.roles = v),
    _maybe(c('invoices', 'view'), () => api.invoices(status: 3)).then((v) => d.overdue = v),
    _maybe(c('reviews', 'approve'), api.reviewQueue).then((v) => d.queue = v),
    _maybe(c('jobs', 'view'), () => api.jobs(status: 3, limit: 50)).then((v) => d.failedRuns = v?.list('items')),
    _maybe(c('applications', 'list'), () => api.applications(stage: 0)).then((v) => d.applied = v),
    _maybe(c('interviews', 'view'), () => api.interviews(mine: true, to: week)).then((v) => d.interviews = v),
  ]);
  return d;
}

List<_Need> _needs(_Data d) {
  final out = <_Need>[];
  final me = session.account?.s('id');
  final open = d.openTickets ?? [];
  if (open.isNotEmpty) {
    final mine = open.where((t) => t['staff'] == me).length;
    final nobody = open.where((t) => t['staff'] == null).length;
    final meta = [if (mine > 0) '${n(mine)} assigned to you', if (nobody > 0) '${n(nobody)} unassigned'].join(' · ');
    out.add(
      _Need(
        Icons.confirmation_number_outlined,
        '${n(open.length)}${d.moreTickets ? '+' : ''} open ticket${open.length == 1 ? '' : 's'}',
        meta.isEmpty ? 'Users are waiting for a reply' : meta,
        '/tickets',
        Tone.wait,
      ),
    );
  }
  final w = d.counts?.n('testimonials') ?? 0;
  if (w > 0) {
    out.add(
      _Need(
        Icons.format_quote_outlined,
        '${n(w)} testimonial${w == 1 ? '' : 's'} waiting for review',
        'Nothing shows on the website until approved',
        '/testimonials',
        Tone.wait,
      ),
    );
  }
  final disputed = (d.suspensions ?? []).where((s) => s.i('status') == 1 || s.i('status') == 2).length;
  if (disputed > 0) {
    out.add(
      _Need(
        Icons.block,
        '${n(disputed)} suspension${disputed == 1 ? '' : 's'} disputed or in review',
        'Decide whether to lift them',
        '/users?tab=suspensions',
        Tone.bad,
      ),
    );
  }
  final late = d.overdue ?? [];
  if (late.isNotEmpty) {
    final owed = <String, int>{};
    for (final i in late) {
      final left = i.i('amount') - i.i('paid');
      owed[i.str('currency')] = (owed[i.str('currency')] ?? 0) + (left > 0 ? left : 0);
    }
    final meta = '${owed.entries.map((e) => money(e.value, e.key)).join(' + ')} outstanding';
    out.add(
      _Need(
        Icons.account_balance_wallet_outlined,
        '${n(late.length)} overdue invoice${late.length == 1 ? '' : 's'}',
        meta,
        '/billing/invoices?status=3',
        Tone.bad,
      ),
    );
  }
  final queue = d.queue ?? [];
  if (queue.isNotEmpty) {
    final lessons = queue.where((x) => x['kind'] == 'lessons').length;
    final qs = queue.length - lessons;
    final meta = [if (lessons > 0) plural(lessons, 'lesson'), if (qs > 0) plural(qs, 'question')].join(' · ');
    out.add(_Need(Icons.rate_review_outlined, '${n(queue.length)} waiting for your review', meta, '/reviews', Tone.wait));
  }
  // AI runs: failures in the last 7 days (cancelled runs are not failures)
  final weekAgo = DateTime.now().millisecondsSinceEpoch - 7 * 86400000;
  final failed = (d.failedRuns ?? []).where((j) => j.i('created') >= weekAgo && j['error'] != 'cancelled').toList();
  if (failed.isNotEmpty) {
    final lessons = failed.map((j) => j['lesson']).toSet().length;
    out.add(
      _Need(
        Icons.auto_awesome_outlined,
        '${n(failed.length)}${failed.length == 50 ? '+' : ''} AI run${failed.length == 1 ? '' : 's'} failed this week',
        'On ${plural(lessons, 'lesson')} · retry or check the error',
        '/ai?status=failed',
        Tone.bad,
      ),
    );
  }
  final fresh = (d.applied ?? []).where((a) => a.i('stage') == 0).toList();
  if (fresh.isNotEmpty) {
    final openings = {for (final a in fresh) a.str('opening'): a.str('opening_title')};
    final one = openings.length == 1;
    out.add(
      _Need(
        Icons.person_search_outlined,
        '${n(fresh.length)} new applicant${fresh.length == 1 ? '' : 's'} to screen',
        one ? 'For ${openings.values.first}' : 'Across ${n(openings.length)} openings',
        one ? '/hiring/${openings.keys.first}' : '/hiring',
        Tone.info,
      ),
    );
  }
  final iv = d.interviews ?? [];
  final due = iv.where((i) => i.i('mine_due') == 1).toList();
  if (due.isNotEmpty) {
    out.add(
      _Need(
        Icons.assignment_outlined,
        '${plural(due.length, 'scorecard')} to fill',
        due.length == 1 ? '${due[0].str('user_name')} for ${due[0].str('opening_title')}' : 'Interviews you sat on',
        '/hiring/${due[0]['opening']}/${due[0]['application']}',
        Tone.wait,
      ),
    );
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  final soon = iv.where((i) => i.i('status') == 0 && i.i('starts') >= now).toList();
  if (soon.isNotEmpty) {
    final when = DateFormat('EEE HH:mm').format(DateTime.fromMillisecondsSinceEpoch(soon[0].i('starts')));
    out.add(
      _Need(
        Icons.event_outlined,
        '${plural(soon.length, 'interview')} this week',
        'Next: ${soon[0].str('user_name')}, $when',
        '/hiring/${soon[0]['opening']}/${soon[0]['application']}',
        Tone.info,
      ),
    );
  }
  final trial = d.counts?.n('trials') ?? 0;
  if (trial > 0) {
    out.add(
      _Need(
        Icons.school_outlined,
        '${n(trial)} school${trial == 1 ? '' : 's'} on trial',
        'Move them to active once they are set up',
        '/schools?status=0',
        Tone.info,
      ),
    );
  }
  final paused = (d.staff ?? []).where((s) => s.i('status') == 2).length;
  if (paused > 0) {
    out.add(_Need(Icons.pause_circle_outline, '${n(paused)} staff member${paused == 1 ? '' : 's'} paused', 'Paused staff hold no access', '/staff', Tone.off));
  }
  return out;
}

String _greeting() {
  final h = DateTime.now().hour;
  return h < 12
      ? 'Good morning'
      : h < 17
      ? 'Good afternoon'
      : 'Good evening';
}

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  late Future<_Data> _data = _load();

  Future<void> _refresh() async {
    final f = _load();
    setState(() => _data = f);
    await f;
    await session.refreshMe();
  }

  @override
  Widget build(BuildContext context) {
    final acct = session.account;
    final first = (acct?.str('name') ?? '').split(RegExp(r'\s+')).first;
    final roles = session.me?.list('roles') ?? [];
    return RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: PageBody(
          child: FutureBuilder<_Data>(
            future: _data,
            builder: (context, snap) {
              final d = snap.data;
              final main = _NeedsBlock(data: d);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageHead(title: '${_greeting()}, $first', sub: '${acct?.obj('staff')?.str('title') ?? 'Eduxal staff'} · ${plural(roles.length, 'role')}'),
                  _Kpis(data: d),
                  const SizedBox(height: 18),
                  main,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.data});
  final _Data? data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final loading = d == null;
    final failed = d?.countsFailed ?? false;
    int? count(String k) => d?.counts?.n(k);
    // A card shows while counts load or failed (if its section is visible), and once its total came back.
    bool has(String k, bool visible) => loading || failed ? visible : count(k) != null;
    final cards = <Widget>[
      if (has('schools', session.canAny('schools', 'list'))) _Kpi('Schools', '/schools', d, count('schools'), '${n(count('trials') ?? 0)} on trial'),
      if (has('users', session.canAny('users', 'search'))) _Kpi('People', '/users', d, count('users'), 'accounts, not counting deleted'),
      if (has('staff', session.canAny('staff', 'list')))
        _Kpi('Staff', '/staff', d, count('staff'), d?.staff == null ? 'current staff' : '${n(d!.staff!.where((s) => s.i('status') == 1).length)} active'),
      if (has('curriculums', session.canAny('curriculums', 'view')))
        _Kpi(
          'Curriculums',
          '/curriculum',
          d,
          count('curriculums'),
          count('lessons') != null ? '${plural(count('lessons')!, 'lesson')} in use' : 'in the catalogue',
        ),
      if (has('suspensions', session.canAny('suspensions', 'list')))
        _Kpi('Open suspensions', '/users?tab=suspensions', d, count('suspensions'), 'not lifted yet'),
      if (has('testimonials', session.canAny('testimonials', 'view all')))
        _Kpi('Testimonials to review', '/testimonials', d, count('testimonials'), 'submitted by school owners'),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    // As the web: one strip between two lines, cells at least 170 wide, a thin line between cells.
    return LayoutBuilder(
      builder: (context, c) {
        // Phones (under 760): two columns with lines between rows, as the web's media rule.
        final phone = MediaQuery.sizeOf(context).width < 760;
        final cols = phone ? 2 : (c.maxWidth / 170).floor().clamp(1, cards.length);
        final pad = phone ? 12.0 : 16.0;
        return Container(
          decoration: const BoxDecoration(
            border: Border.symmetric(horizontal: BorderSide(color: Ex.line)),
          ),
          child: Column(
            children: [
              for (var r = 0; r * cols < cards.length; r++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var j = 0; j < cols; j++)
                        Expanded(
                          child: r * cols + j >= cards.length
                              ? const SizedBox.shrink()
                              : Container(
                                  constraints: BoxConstraints(minHeight: phone ? 96 : 112),
                                  padding: EdgeInsets.fromLTRB(j == 0 ? 0 : pad, pad + 2, pad, pad + 2),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: j == 0 ? BorderSide.none : const BorderSide(color: Ex.line2),
                                      top: r == 0 ? BorderSide.none : const BorderSide(color: Ex.line2),
                                    ),
                                  ),
                                  child: cards[r * cols + j],
                                ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.path, this.data, this.value, this.sub);
  final String label;
  final String path;
  final _Data? data;
  final int? value;
  final String sub;
  @override
  Widget build(BuildContext context) {
    final loading = data == null;
    final failed = data?.countsFailed ?? false;
    return InkWell(
      onTap: () => context.go(path),
      hoverColor: Colors.transparent,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Ex.text(size: 13, color: Ex.muted, weight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            if (loading)
              Container(
                height: 30,
                width: 70,
                decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(8)),
              )
            else
              Text(failed ? '—' : n(value ?? 0), style: Ex.heading(size: 30, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(
              loading ? ' ' : (failed ? 'Could not load' : sub),
              style: Ex.text(size: 12.5, color: Ex.muted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _NeedsBlock extends StatelessWidget {
  const _NeedsBlock({required this.data});
  final _Data? data;
  @override
  Widget build(BuildContext context) {
    final d = data;
    final needs = d == null ? null : _needs(d);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('Needs you', top: 22, trailing: needs == null ? null : Text(n(needs.length), style: Ex.mutedSmall)),
        if (needs == null)
          const Skeleton(rows: 2, height: 64)
        else if (needs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text('All clear. Nothing waiting on you right now.', style: Ex.text(color: Ex.muted)),
          )
        else
          for (final x in needs)
            LineTile(
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: x.tone.bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(x.icon, size: 18, color: x.tone.fg),
              ),
              title: Text(x.title),
              subtitle: x.meta.isEmpty ? null : Text(x.meta),
              trailing: const Icon(Icons.chevron_right, color: Ex.muted),
              onTap: () => context.go(x.path),
            ),
      ],
    );
  }
}

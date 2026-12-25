// Overview: today's summary, picture tiles (rings, sparklines, day bars) built from real
// totals and recent rows, what needs the caller, and who joined lately.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'dart:math' as math;

import '../api.dart';
import '../names.dart';
import 'jobs_widgets.dart' show usd;
import 'overview_widgets.dart';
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
  // For the tiles' pictures: recent rows with `created` stamps and statuses (newest first, up to 200).
  List<Json>? schools, users, invoices, runs;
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
    _maybe(c('invoices', 'view'), () => api.invoices()).then((v) {
      d.invoices = v;
      d.overdue = v?.where((i) => i.i('status') == 3).toList();
    }),
    _maybe(c('schools', 'list'), () => api.schools(limit: 200)).then((v) => d.schools = v?.list('items')),
    _maybe(c('users', 'search'), () => api.users(limit: 200)).then((v) => d.users = v?.list('items')),
    _maybe(c('jobs', 'view'), () => api.jobs(limit: 200)).then((v) => d.runs = v?.list('items')),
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
  // Only work the caller may actually do shows here (gated per action, as the customer app).
  bool may(String r, String a) => session.canAny(r, a);
  if (open.isNotEmpty && (may('tickets', 'reply') || may('tickets', 'assign'))) {
    final mine = open.where((t) => t['staff'] == me).length;
    final nobody = open.where((t) => t['staff'] == null).length;
    final meta = [if (mine > 0) '${n(mine)} assigned to you', if (nobody > 0) '${n(nobody)} unassigned'].join(' · ');
    out.add(
      _Need(
        LucideIcons.appWindow,
        '${n(open.length)}${d.moreTickets ? '+' : ''} open ticket${open.length == 1 ? '' : 's'}',
        meta.isEmpty ? 'Users are waiting for a reply' : meta,
        '/tickets',
        Tone.wait,
      ),
    );
  }
  final w = d.counts?.n('testimonials') ?? 0;
  if (w > 0 && may('testimonials', 'approve')) {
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
  if (disputed > 0 && (may('suspensions', 'lift') || may('suspensions', 'review'))) {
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
  if (late.isNotEmpty && may('invoices', 'record payment')) {
    final owed = <String, int>{};
    for (final i in late) {
      final left = i.i('amount') - i.i('paid');
      owed[i.str('currency')] = (owed[i.str('currency')] ?? 0) + (left > 0 ? left : 0);
    }
    final meta = '${owed.entries.map((e) => money(e.value, e.key)).join(' + ')} outstanding';
    out.add(_Need(LucideIcons.creditCard, '${n(late.length)} overdue invoice${late.length == 1 ? '' : 's'}', meta, '/billing/invoices?status=3', Tone.bad));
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
  if (failed.isNotEmpty && may('jobs', 'retry')) {
    final lessons = failed.map((j) => j['lesson']).toSet().length;
    out.add(
      _Need(
        LucideIcons.clipboardCheck,
        '${n(failed.length)}${failed.length == 50 ? '+' : ''} AI run${failed.length == 1 ? '' : 's'} failed this week',
        'On ${plural(lessons, 'lesson')} · retry or check the error',
        '/ai?status=failed',
        Tone.bad,
      ),
    );
  }
  final fresh = (d.applied ?? []).where((a) => a.i('stage') == 0).toList();
  if (fresh.isNotEmpty && (may('applications', 'shortlist') || may('applications', 'reject'))) {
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
  if (trial > 0 && may('schools', 'change status')) {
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
    final wide = isWide(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: PageBody(
          child: FutureBuilder<_Data>(
            future: _data,
            builder: (context, snap) {
              final d = snap.data;
              final needs = d == null ? null : _needs(d);
              final tiles = _tiles(d);
              final people = _Recent(data: d);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(child: _Hero(needs: needs)),
                  SizedBox(height: wide ? 26 : 20),
                  if (tiles.any((t) => !t.mini))
                    wide ? _TileGrid(tiles: [...tiles.where((t) => !t.mini)]) : _TileCarousel(tiles: [...tiles.where((t) => !t.mini)]),
                  if (tiles.any((t) => t.mini)) ...[
                    SizedBox(height: wide ? 16 : 12),
                    _MiniGrid(tiles: [...tiles.where((t) => t.mini)]),
                  ],
                  SizedBox(height: wide ? 30 : 24),
                  if (wide && d?.users != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 2, child: _NeedsBlock(needs: needs, columns: 1)),
                        const SizedBox(width: 28),
                        Expanded(child: people),
                      ],
                    )
                  else ...[
                    _NeedsBlock(needs: needs, columns: wide ? 2 : 1),
                    if (d?.users != null) ...[const SizedBox(height: 26), people],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The page title with today's date, and one line on what is waiting (no greeting: Geek, Dec 20).
class _Hero extends StatelessWidget {
  const _Hero({required this.needs});
  final List<_Need>? needs;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final urgent = needs?.where((x) => x.tone == Tone.bad).length ?? 0;
    final count = needs?.length;
    final status = Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
      decoration: BoxDecoration(
        color: count == null ? Ex.paper3 : (count == 0 ? Ex.tealSoft : (urgent > 0 ? Ex.redSoft : Ex.amberSoft)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Pulse(color: count == null ? Ex.faint : (count == 0 ? Ex.teal : (urgent > 0 ? Ex.red : const Color(0xFFE0A100)))),
          const SizedBox(width: 8),
          Text(
            count == null
                ? 'Checking what needs you…'
                : count == 0
                ? 'All clear today'
                : '${plural(count, 'thing')} need${count == 1 ? 's' : ''} you${urgent > 0 ? ' · $urgent urgent' : ''}',
            style: Ex.text(
              size: 13.5,
              weight: FontWeight.w600,
              color: count == null ? Ex.muted : (count == 0 ? Ex.tealInk : (urgent > 0 ? Ex.redInk : Ex.amberInk)),
            ),
          ),
        ],
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat('EEEE, d MMMM').format(DateTime.now()).toUpperCase(),
          style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.tealInk).copyWith(letterSpacing: 1.1),
        ),
        const SizedBox(height: 6),
        Text(
          'Overview',
          style: Ex.heading(size: wide ? 34 : 28, weight: FontWeight.w800).copyWith(letterSpacing: -0.6, height: 1.1),
        ),
      ],
    );
    // Phones: the app bar is enough; only what needs you (Geek, Dec 20: fewer words, no repeated titles).
    if (!wide) return Align(alignment: Alignment.centerLeft, child: status);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: text),
        status,
      ],
    );
  }
}

/// A dot with a slow ring pulsing out of it.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color});
  final Color color;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 14,
    height: 14,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 6 + 8 * _c.value,
            height: 6 + 8 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: 0.35 * (1 - _c.value)),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
          ),
        ],
      ),
    ),
  );
}

/// One picture tile: icon, label, a big number that counts up, a picture, and a line under it.
class _TileSpec {
  const _TileSpec({
    required this.icon,
    required this.tone,
    required this.label,
    required this.path,
    this.value,
    this.text,
    this.sub = '',
    this.picture,
    this.side,
    this.mini = false,
  });

  /// A plain number with no picture: shown as a compact card under the big tiles.
  final bool mini;
  final IconData icon;
  final Tone tone;
  final String label;
  final String path;
  final int? value;

  /// Shown instead of [value] (e.g. an amount of money).
  final String? text;
  final String sub;

  /// Under the number, full width (sparkline, bars).
  final Widget? picture;

  /// To the right of the number (a ring).
  final Widget? side;
}

List<_TileSpec> _tiles(_Data? d) {
  final loading = d == null;
  final failed = d?.countsFailed ?? false;
  int? count(String k) => d?.counts?.n(k);
  bool has(String k, bool visible) => loading || failed ? visible : count(k) != null;
  final out = <_TileSpec>[];
  final now = DateTime.now().millisecondsSinceEpoch;
  const week = 7 * 86400000;

  if (has('schools', session.canAny('schools', 'list'))) {
    final list = d?.schools ?? [];
    final by = <int, int>{};
    for (final s in list) {
      by[s.i('status')] = (by[s.i('status')] ?? 0) + 1;
    }
    final trials = count('trials') ?? by[0] ?? 0;
    final total = count('schools') ?? list.length;
    final active = by[1] ?? (list.isEmpty ? total - trials : 0);
    final schoolSlices = [
      Slice(active, Ex.teal, 'Active'),
      Slice(trials, Ex.ink2, 'Trial'),
      Slice(by[2] ?? 0, Ex.red, 'Suspended'),
      Slice(by[3] ?? 0, Ex.faint, 'Closed'),
    ];
    out.add(
      _TileSpec(
        icon: LucideIcons.graduationCap,
        tone: Tone.ok,
        label: 'Schools',
        path: '/schools',
        value: count('schools'),
        sub: '${plural(list.where((x) => x.i('created') >= now - 30 * 86400000).length, 'school')} joined in 30 days',
        picture: d?.schools == null ? null : _legend(schoolSlices),
        side: Ring(
          slices: schoolSlices,
          center: active == 0
              ? const Icon(LucideIcons.graduationCap, size: 16, color: Ex.ink2)
              : Text('${(active * 100 / total).round()}%', style: Ex.text(size: 12, weight: FontWeight.w700)),
        ),
      ),
    );
  }
  if (has('users', session.canAny('users', 'search'))) {
    final stamps = (d?.users ?? []).map((u) => u.i('created'));
    final weeks = buckets(stamps);
    final thisWeek = stamps.where((s) => s >= now - week).length;
    out.add(
      _TileSpec(
        icon: LucideIcons.users,
        tone: Tone.info,
        label: 'People',
        path: '/users',
        value: count('users'),
        sub: thisWeek > 0 ? '+${n(thisWeek)} joined in the last 7 days' : 'No one new in the last 7 days',
        picture: d?.users == null ? null : Spark(values: weeks, color: Ex.ink2),
      ),
    );
  }
  if (has('staff', session.canAny('staff', 'list'))) {
    final list = d?.staff ?? [];
    final by = <int, int>{};
    for (final s in list) {
      by[s.i('status')] = (by[s.i('status')] ?? 0) + 1;
    }
    final active = by[1] ?? 0;
    final staffSlices = [Slice(active, Ex.teal, 'Active'), Slice(by[0] ?? 0, Ex.ink2, 'Trial'), Slice(by[2] ?? 0, const Color(0xFFE0A100), 'Paused')];
    out.add(
      _TileSpec(
        icon: LucideIcons.userRound,
        tone: Tone.ok,
        label: 'Staff',
        path: '/staff',
        value: count('staff'),
        sub: d?.staff == null || active + (by[0] ?? 0) + (by[2] ?? 0) == 0
            ? 'Current staff'
            : '${(active * 100 / (active + (by[0] ?? 0) + (by[2] ?? 0))).round()}% of current staff active',
        picture: d?.staff == null ? null : _legend(staffSlices),
        side: d?.staff == null
            ? null
            : Ring(
                slices: staffSlices,
                center: const Icon(LucideIcons.userRound, size: 16, color: Ex.tealInk),
              ),
      ),
    );
  }
  if (session.canAny('invoices', 'view') && (loading || d.invoices != null)) {
    final list = (d?.invoices ?? []).where((i) => const {1, 2, 3}.contains(i.i('status'))).toList();
    // The currency most invoices use; the tile speaks one currency.
    final cur = <String, int>{};
    for (final i in list) {
      cur[i.str('currency')] = (cur[i.str('currency')] ?? 0) + 1;
    }
    final main = cur.entries.isEmpty ? 'KES' : (cur.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    var billed = 0, paid = 0;
    for (final i in list.where((i) => i.str('currency') == main)) {
      billed += i.i('amount');
      paid += math.min(i.i('paid'), i.i('amount'));
    }
    final overdue = list.where((i) => i.i('status') == 3).length;
    out.add(
      _TileSpec(
        icon: LucideIcons.creditCard,
        tone: overdue > 0 ? Tone.bad : Tone.ok,
        label: 'Outstanding',
        path: '/billing/invoices',
        text: loading ? null : _short(billed - paid, main),
        sub: overdue > 0 ? '${plural(overdue, 'invoice')} overdue' : 'Nothing overdue',
        picture: loading
            ? null
            : _legend([Slice(paid, Ex.teal, 'Paid'), Slice(billed - paid, overdue > 0 ? Ex.red : Ex.ink2, 'Owed')], (v) => _short(v.toInt(), main)),
        side: Ring(
          slices: [Slice(paid, Ex.teal, 'Paid'), Slice(billed - paid, overdue > 0 ? Ex.red : Ex.ink2, 'Owed')],
          center: Text(billed == 0 ? '–' : '${(paid * 100 / billed).round()}%', style: Ex.text(size: 11.5, weight: FontWeight.w700)),
        ),
      ),
    );
  }
  if (session.canAny('jobs', 'view') && (loading || d.runs != null)) {
    final recent = (d?.runs ?? []).where((j) => j.i('created') >= now - week).toList();
    final good = buckets(recent.where((j) => j.i('status') != 3).map((j) => j.i('created')), count: 7, days: 1);
    final bad = buckets(recent.where((j) => j.i('status') == 3).map((j) => j.i('created')), count: 7, days: 1);
    final failedN = bad.fold(0, (a, b) => a + b);
    out.add(
      _TileSpec(
        icon: LucideIcons.clipboardCheck,
        tone: failedN > 0 ? Tone.wait : Tone.info,
        label: 'AI runs, last 7 days',
        path: '/ai',
        value: loading ? null : recent.length,
        sub: recent.isEmpty
            ? 'No runs this week'
            : '${((recent.length - failedN) * 100 / recent.length).round()}% finished${failedN > 0 ? ' · $failedN failed' : ''}'
                  '${recent.any((j) => j['cost'] != null) ? ' · ${usd(recent.fold<int>(0, (a, j) => a + j.i('cost')))}' : ''}',
        picture: d == null ? null : DayBars(good: good, bad: bad),
      ),
    );
  }
  if (has('curriculums', session.canAny('curriculums', 'view'))) {
    out.add(
      _TileSpec(
        icon: LucideIcons.bookOpen,
        tone: Tone.info,
        label: 'Lessons in use',
        mini: true,
        path: '/curriculum',
        value: count('lessons') ?? count('curriculums'),
        sub: 'Across ${plural(count('curriculums') ?? 0, 'curriculum')}',
      ),
    );
  }
  if (session.canAny('tickets', 'list') && (loading || d.openTickets != null)) {
    final open = d?.openTickets ?? [];
    final nobody = open.where((t) => t['staff'] == null).length;
    out.add(
      _TileSpec(
        icon: LucideIcons.messagesSquare,
        tone: open.isEmpty ? Tone.ok : Tone.wait,
        label: 'Open tickets',
        path: '/tickets',
        value: loading ? null : open.length,
        sub: open.isEmpty ? 'Inbox zero' : (nobody > 0 ? '${n(nobody)} not picked up yet' : 'All picked up'),
        picture: open.isEmpty ? null : _legend([Slice(open.length - nobody, Ex.teal, 'Assigned'), Slice(nobody, const Color(0xFFE0A100), 'Unassigned')]),
        side: open.isEmpty
            ? null
            : Ring(
                slices: [Slice(open.length - nobody, Ex.teal, 'Assigned'), Slice(nobody, const Color(0xFFE0A100), 'Unassigned')],
                center: const Icon(LucideIcons.inbox, size: 16, color: Ex.amberInk),
              ),
      ),
    );
  }
  if (has('suspensions', session.canAny('suspensions', 'list'))) {
    out.add(
      _TileSpec(
        icon: LucideIcons.ban,
        tone: (count('suspensions') ?? 0) > 0 ? Tone.bad : Tone.off,
        label: 'Open suspensions',
        mini: true,
        path: '/users?tab=suspensions',
        value: count('suspensions'),
        sub: 'Not lifted yet',
      ),
    );
  }
  if (has('testimonials', session.canAny('testimonials', 'view all'))) {
    out.add(
      _TileSpec(
        icon: LucideIcons.quote,
        tone: (count('testimonials') ?? 0) > 0 ? Tone.wait : Tone.off,
        label: 'Testimonials to review',
        mini: true,
        path: '/testimonials',
        value: count('testimonials'),
        sub: 'From school owners',
      ),
    );
  }
  if (failed) {
    return [
      for (final t in out)
        _TileSpec(
          icon: t.icon,
          tone: t.tone,
          label: t.label,
          path: t.path,
          mini: t.mini,
          text: t.text ?? (t.value == null ? '—' : null),
          value: t.value,
          sub: t.value == null && t.text == null ? 'Could not load' : t.sub,
          picture: t.picture,
          side: t.side,
        ),
    ];
  }
  return out;
}

/// A ring's legend: one dot per non-empty slice, with its count (or text).
Widget _legend(List<Slice> slices, [String Function(num)? fmt]) =>
    Wrap(spacing: 14, runSpacing: 4, children: [for (final x in slices.where((x) => x.value > 0)) LegendDot(x.color, '${x.label} ${(fmt ?? n)(x.value)}')]);

/// 1 234 500 cents -> "KES 12.3K".
String _short(int cents, String currency) {
  final v = cents / 100;
  final s = v >= 1e6 ? '${(v / 1e6).toStringAsFixed(1)}M' : (v >= 1e4 ? '${(v / 1e3).toStringAsFixed(1)}K' : NumberFormat('#,##0').format(v));
  return '$currency $s';
}

class _Tile extends StatefulWidget {
  const _Tile({required this.spec});
  final _TileSpec spec;
  static const height = 180.0;
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final t = widget.spec;
    final loading = t.value == null && t.text == null;
    final number = Ex.heading(size: 32, weight: FontWeight.w800).copyWith(letterSpacing: -0.8, height: 1.05);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: _Tile.height,
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: Ex.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _hover ? Ex.line3 : Ex.line),
          boxShadow: [
            BoxShadow(
              color: Ex.ink.withValues(alpha: _hover ? 0.08 : 0.03),
              blurRadius: _hover ? 22 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go(t.path),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(color: t.tone.bg, borderRadius: BorderRadius.circular(10)),
                            child: Icon(t.icon, size: 17, color: t.tone.fg),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.label,
                              style: Ex.text(size: 13.5, weight: FontWeight.w600, color: Ex.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: _hover ? 1 : 0.35,
                            child: const Icon(LucideIcons.arrowUpRight, size: 16, color: Ex.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: loading
                                ? Container(
                                    height: 32,
                                    width: 80,
                                    margin: const EdgeInsets.only(right: 60),
                                    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(8)),
                                  )
                                : (t.text != null
                                      ? FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(t.text!, style: number),
                                        )
                                      : CountUp(t.value!, style: number)),
                          ),
                          if (t.side != null && !loading) ...[const SizedBox(width: 10), t.side!],
                        ],
                      ),
                      const Spacer(),
                      if (t.picture != null && !loading) t.picture!,
                      const SizedBox(height: 8),
                      Text(
                        loading ? ' ' : t.sub,
                        style: Ex.text(size: 12.5, color: Ex.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniGrid extends StatelessWidget {
  const _MiniGrid({required this.tiles});
  final List<_TileSpec> tiles;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = isWide(context);
      final gap = wide ? 16.0 : 10.0;
      final cols = wide ? (c.maxWidth / 250).floor().clamp(1, tiles.length) : tiles.length.clamp(1, 3);
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, t) in tiles.indexed)
            SizedBox(
              width: w,
              child: Reveal(
                delay: Duration(milliseconds: 150 + 60 * i),
                child: _Mini(spec: t, stacked: !wide),
              ),
            ),
        ],
      );
    },
  );
}

/// A compact number card: icon, number, label.
class _Mini extends StatelessWidget {
  const _Mini({required this.spec, this.stacked = false});
  final _TileSpec spec;

  /// Phones: icon over number over label, three to a row.
  final bool stacked;
  @override
  Widget build(BuildContext context) {
    final t = spec;
    final loading = t.value == null && t.text == null;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Ex.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(t.path),
        child: Padding(
          padding: EdgeInsets.all(stacked ? 12 : 14),
          child: Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Container(
                width: stacked ? 32 : 38,
                height: stacked ? 32 : 38,
                decoration: BoxDecoration(color: t.tone.bg, borderRadius: BorderRadius.circular(stacked ? 10 : 12)),
                child: Icon(t.icon, size: stacked ? 16 : 18, color: t.tone.fg),
              ),
              SizedBox(width: 12, height: stacked ? 10 : 0),
              Flexible(
                fit: stacked ? FlexFit.loose : FlexFit.tight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    loading
                        ? Container(
                            height: 22,
                            width: 40,
                            decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(6)),
                          )
                        : (t.text != null
                              ? Text(t.text!, style: Ex.heading(size: 22, weight: FontWeight.w800))
                              : CountUp(t.value!, style: Ex.heading(size: 22, weight: FontWeight.w800))),
                    SizedBox(
                      height: stacked ? 34 : null,
                      child: Text(
                        t.label,
                        style: Ex.text(size: 12.5, color: Ex.muted, height: 1.3),
                        maxLines: stacked ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});
  final List<_TileSpec> tiles;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      const gap = 16.0;
      // Fewest empty slots in the last row: 6 tiles -> 3 + 3, not 4 + 2.
      final most = (c.maxWidth / 250).floor().clamp(1, 4);
      var cols = most;
      if (tiles.length > most) {
        var best = 99;
        for (var k = most; k >= 2; k--) {
          final empty = (k - tiles.length % k) % k;
          if (empty < best) {
            best = empty;
            cols = k;
          }
        }
      } else {
        cols = tiles.length;
      }
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, t) in tiles.indexed)
            SizedBox(
              width: w,
              child: Reveal(
                delay: Duration(milliseconds: 60 * i),
                child: _Tile(spec: t),
              ),
            ),
        ],
      );
    },
  );
}

/// Phones: tiles in a row that scrolls sideways and snaps, with dots under it.
class _TileCarousel extends StatefulWidget {
  const _TileCarousel({required this.tiles});
  final List<_TileSpec> tiles;
  @override
  State<_TileCarousel> createState() => _TileCarouselState();
}

class _TileCarouselState extends State<_TileCarousel> {
  final _page = PageController(viewportFraction: 0.8);
  double _at = 0;

  @override
  void initState() {
    super.initState();
    _page.addListener(() => setState(() => _at = _page.page ?? 0));
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // Bleed to the screen edges so the next tile peeks in.
      Transform.translate(
        offset: const Offset(-16, 0),
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          height: 196,
          child: PageView.builder(
            controller: _page,
            padEnds: false,
            itemCount: widget.tiles.length,
            itemBuilder: (context, i) => Padding(
              padding: EdgeInsets.fromLTRB(i == 0 ? 16 : 6, 6, 6, 10),
              child: Reveal(
                delay: Duration(milliseconds: 70 * i),
                child: _Tile(spec: widget.tiles[i]),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.tiles.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: (_at - i).abs() < 0.5 ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(color: (_at - i).abs() < 0.5 ? Ex.ink : Ex.line3, borderRadius: BorderRadius.circular(3)),
            ),
        ],
      ),
    ],
  );
}

class _NeedsBlock extends StatelessWidget {
  const _NeedsBlock({required this.needs, this.columns = 1});
  final List<_Need>? needs;
  final int columns;
  @override
  Widget build(BuildContext context) {
    final list = needs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Needs you', style: Ex.heading(size: 20, weight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            if (list != null && list.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(color: Ex.ink, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  n(list.length),
                  style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.white),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (list == null)
          const Skeleton(rows: 3, height: 72)
        else if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(LucideIcons.circleCheck, color: Ex.tealInk),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'All clear. Nothing is waiting on you right now.',
                    style: Ex.text(weight: FontWeight.w600, color: Ex.tealInk),
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, c) {
              const gap = 12.0;
              final w = (c.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (i, x) in list.indexed)
                    SizedBox(
                      width: w,
                      child: Reveal(
                        delay: Duration(milliseconds: 200 + 50 * i),
                        child: _NeedCard(need: x),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _NeedCard extends StatefulWidget {
  const _NeedCard({required this.need});
  final _Need need;
  @override
  State<_NeedCard> createState() => _NeedCardState();
}

class _NeedCardState extends State<_NeedCard> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final x = widget.need;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: Ex.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _hover ? Ex.line3 : Ex.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go(x.path),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Severity stripe: colour plus the icon's shape carry it.
                  Container(
                    width: 4,
                    margin: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: x.tone.fg,
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: x.tone.bg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(x.icon, size: 20, color: x.tone.fg),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(x.title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                          if (x.meta.isNotEmpty) ...[const SizedBox(height: 2), Text(x.meta, style: Ex.mutedSmall)],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: _hover ? Ex.ink : Ex.paper3, shape: BoxShape.circle),
                        child: Icon(LucideIcons.arrowRight, size: 16, color: _hover ? Ex.white : Ex.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The newest accounts: avatar, name and when they joined.
class _Recent extends StatelessWidget {
  const _Recent({required this.data});
  final _Data? data;
  @override
  Widget build(BuildContext context) {
    final list = (data?.users ?? []).take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Joined lately', style: Ex.heading(size: 20, weight: FontWeight.w800)),
            ),
            TextButton(
              onPressed: () => context.go('/users'),
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('All people'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Ex.line),
          ),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text('No accounts yet.', style: Ex.mutedSmall),
                ),
              for (final (i, u) in list.indexed)
                Reveal(
                  delay: Duration(milliseconds: 260 + 50 * i),
                  child: InkWell(
                    onTap: () => context.go('/users/${u.str('id')}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        border: i == list.length - 1 ? null : const Border(bottom: BorderSide(color: Ex.line2)),
                      ),
                      child: Row(
                        children: [
                          PersonAvatar(name: u.str('name'), id: u.s('id'), photo: u.n('photo'), size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              u.str('name'),
                              style: Ex.text(size: 14.5, weight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(ago(u.n('created')), style: Ex.mutedSmall),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

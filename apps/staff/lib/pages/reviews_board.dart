// "My reviews" and the monthly leaderboard of the Reviews page (reviews.dart).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'content_doc.dart';
import 'content_widgets.dart';
import 'reviews_pane.dart';

// ---------- my reviews ----------

/// What a review was on, from the row itself (lesson name, path and question stem come with it).
String _reviewTitle(Json r) => r.i('resource') == 8 ? 'Question in ${r.s('name') ?? 'a removed lesson'}' : r.s('name') ?? 'A removed lesson';

class MyReviews extends StatelessWidget {
  const MyReviews({super.key});

  // The curriculum link needs the item's ids, so it is looked up only when opened.
  Future<void> _open(BuildContext context, Json r) async {
    try {
      final w = await whereIs(r.i('resource') == 7 ? 'lessons' : 'questions', r.str('object'));
      if (context.mounted) context.go(w.href);
    } catch (e) {
      toastError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Loads<List<Json>>(
      deps: myId(),
      load: () => api.reviews(staff: myId()),
      loading: Padding(
        padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 16),
        child: const Skeleton(rows: 5, height: 64),
      ),
      builder: (context, rows, reload) {
        if (rows.isEmpty) {
          return const EmptyState(icon: Icons.rate_review_outlined, title: 'No reviews yet', body: 'Your verdicts on lessons and questions show here.');
        }
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 0, wide ? 32 : 16, 24),
            children: [
              Group(children: [for (final r in rows) _row(context, r)]),
              if (rows.length >= 300)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Showing your 300 latest reviews.', style: Ex.mutedSmall, textAlign: TextAlign.center),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, Json r) {
    final v = r.i('verdict');
    return LineTile(
      onTap: r.s('lesson') == null ? null : () => _open(context, r),
      leading: ToneIcon(verdictIcon(v), tone: verdictTone(v), size: 32),
      title: Text(_reviewTitle(r)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (r.str('stem').isNotEmpty) Text(r.str('stem'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13)),
          Text(r.s('path') ?? 'No longer in the curriculum', maxLines: 1, overflow: TextOverflow.ellipsis),
          if (r.str('comment').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                r.str('comment'),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Ex.text(size: 13.5, color: Ex.ink2),
              ),
            ),
        ],
      ),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusChip(label(verdictLabel, v)),
          const SizedBox(height: 4),
          Text(ago(r.n('created')), style: Ex.mutedSmall),
        ],
      ),
    );
  }
}

// ---------- leaderboard ----------

String _thisMonth() {
  final d = DateTime.now().toUtc();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

/// The last two years of months, newest first, as "2026-12".
List<String> _months() {
  final d = DateTime.now().toUtc();
  return [for (var k = 0; k < 24; k++) monthKey(DateTime.utc(d.year, d.month - k))];
}

typedef _Curriculums = ({List<(String, String)> mine, List<(String, String)> all});

/// Curriculums the caller works on (from their roles), then the rest they can see.
Future<_Curriculums> _curriculums() async {
  final all = session.canAny('curriculums', 'view') ? [for (final c in await api.curriculums()) (c.str('id'), c.str('name'))] : <(String, String)>[];
  final mine = <String, String>{};
  final roles = (session.me?.list('roles') ?? const <Json>[]).where((r) => levelScopes.contains(r.i('scope')));
  await Future.wait(
    roles.map((r) async {
      try {
        final node = await api.node(levelOfScope[r.i('scope')]!, r.str('object'));
        final root = node.list('path').where((p) => p.i('scope') == 0).firstOrNull;
        if (root != null) {
          mine[root.str('object')] = root.s('name') ?? all.where((c) => c.$1 == root.str('object')).firstOrNull?.$2 ?? 'Curriculum';
        }
      } catch (_) {
        // not visible
      }
    }),
  );
  return (mine: [for (final e in mine.entries) (e.key, e.value)], all: all);
}

class Leaderboard extends StatefulWidget {
  const Leaderboard({super.key, required this.args});
  final RouteArgs args;
  @override
  State<Leaderboard> createState() => _LeaderboardState();
}

class _LeaderboardState extends State<Leaderboard> {
  late final Future<_Curriculums> _list = _curriculums();

  String get _month {
    final m = widget.args.q('month') ?? '';
    return RegExp(r'^\d{4}-\d{2}$').hasMatch(m) ? m : _thisMonth();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return FutureBuilder<_Curriculums>(
      future: _list,
      builder: (context, snap) {
        final l = snap.data;
        if (snap.hasError) return ErrorState(error: snap.error);
        if (l == null) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 16),
            child: const Skeleton(rows: 5, height: 48),
          );
        }
        final mineIds = {for (final c in l.mine) c.$1};
        final options = [...l.mine, ...l.all.where((c) => !mineIds.contains(c.$1))];
        final q = widget.args.q('curriculum');
        final curriculum = q != null && q.isNotEmpty ? q : options.firstOrNull?.$1 ?? '';
        final month = _month;
        return ListView(
          padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 0, wide ? 32 : 16, 24),
          children: [
            _filters(options, curriculum, month),
            const SizedBox(height: 14),
            if (options.isEmpty)
              const EmptyState(icon: Icons.emoji_events_outlined, title: 'No curriculum to rank', body: 'You see the leaderboard of curriculums you work on.')
            else if (curriculum.isNotEmpty)
              Loads<Json>(
                deps: '$curriculum/$month',
                load: () => api.tallies(curriculum, int.parse(month.replaceAll('-', ''))),
                loading: const Skeleton(rows: 5, height: 48),
                builder: (context, board, _) => _Board(board: board, month: month),
              ),
          ],
        );
      },
    );
  }

  Widget _filters(List<(String, String)> options, String curriculum, String month) {
    final months = _months();
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (options.isNotEmpty)
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey('c$curriculum'),
              initialValue: options.any((c) => c.$1 == curriculum) ? curriculum : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Curriculum', isDense: true),
              items: [
                for (final c in options)
                  DropdownMenuItem(
                    value: c.$1,
                    child: Text(c.$2, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setQuery(context, {'curriculum': v}),
            ),
          ),
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<String>(
            key: ValueKey('m$month'),
            initialValue: months.contains(month) ? month : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Month', isDense: true),
            items: [for (final m in months) DropdownMenuItem(value: m, child: Text(monthName(m)))],
            onChanged: (v) => setQuery(context, {'month': v == null || v == _thisMonth() ? null : v}),
          ),
        ),
        Text('Points: lesson review 3 · question review 1 · lesson published 5 · question published 2', style: Ex.mutedSmall),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.board, required this.month});

  /// { month, items: [{rank, staff, name, points, reviews, authored, me}], mine }
  final Json board;
  final String month;

  @override
  Widget build(BuildContext context) {
    final items = board.list('items');
    final table = items.isEmpty
        ? EmptyState(
            icon: Icons.emoji_events_outlined,
            title: 'Nobody has points in ${monthName(month)}',
            body: 'Reviews and published lessons and questions earn points.',
          )
        : Group(children: [if (isWide(context)) const _HeadRow(), for (final r in items) _row(context, r)]);
    final card = _RankCard(board: board, month: month);
    if (!isWide(context)) return Column(children: [card, const SizedBox(height: 14), table]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: table),
        const SizedBox(width: 24),
        SizedBox(width: 300, child: card),
      ],
    );
  }

  Widget _row(BuildContext context, Json r) {
    final name = r.b('me') ? '${r.str('name')} (you)' : r.str('name');
    if (!isWide(context)) {
      return LineTile(
        selected: r.b('me'),
        leading: _Rank(r.i('rank')),
        title: Text(name),
        subtitle: Text('${n(r.i('reviews'))} reviews · ${n(r.i('authored'))} authored'),
        trailing: Text('${n(r.i('points'))} pts', style: Ex.text(size: 15, weight: FontWeight.w700)),
      );
    }
    final cell = Ex.text(size: 14);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: r.b('me') ? Ex.tealSoft.withValues(alpha: 0.6) : null,
        border: const Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Row(
        children: [
          SizedBox(width: 60, child: Center(child: _Rank(r.i('rank')))),
          Expanded(
            child: Row(
              children: [
                PersonAvatar(name: r.str('name'), id: r.s('staff'), size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: Ex.text(size: 14, weight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              n(r.i('points')),
              textAlign: TextAlign.right,
              style: Ex.text(size: 14, weight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(n(r.i('reviews')), textAlign: TextAlign.right, style: cell),
          ),
          SizedBox(
            width: 90,
            child: Text(n(r.i('authored')), textAlign: TextAlign.right, style: cell),
          ),
        ],
      ),
    );
  }
}

class _HeadRow extends StatelessWidget {
  const _HeadRow();
  @override
  Widget build(BuildContext context) {
    final s = Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text('Rank', textAlign: TextAlign.center, style: s),
          ),
          Expanded(child: Text('Staff', style: s)),
          SizedBox(
            width: 80,
            child: Text('Points', textAlign: TextAlign.right, style: s),
          ),
          SizedBox(
            width: 80,
            child: Text('Reviews', textAlign: TextAlign.right, style: s),
          ),
          SizedBox(
            width: 90,
            child: Text('Authored', textAlign: TextAlign.right, style: s),
          ),
        ],
      ),
    );
  }
}

class _Rank extends StatelessWidget {
  const _Rank(this.rank);
  final int rank;
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (rank) {
      1 => (const Color(0xFFFFE7A3), Ex.amberInk),
      2 => (Ex.paper3, Ex.ink2),
      3 => (const Color(0xFFF6DCC8), const Color(0xFF8A4B1F)),
      _ => (Colors.transparent, Ex.muted),
    };
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        '$rank',
        style: Ex.text(size: 13.5, weight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// The caller's rank this month and who is just above them.
class _RankCard extends StatelessWidget {
  const _RankCard({required this.board, required this.month});
  final Json board;
  final String month;
  @override
  Widget build(BuildContext context) {
    final mine = board.obj('mine');
    final items = board.list('items');
    final above = mine == null ? const <Json>[] : items.where((r) => r.i('rank') < mine.i('rank')).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your rank in ${monthName(month)}', style: Ex.mutedSmall),
          const SizedBox(height: 6),
          if (mine == null) ...[
            Text('—', style: Ex.heading(size: 32, weight: FontWeight.w800)),
            Text('No points yet this month. Review or publish something to get on the board.', style: Ex.mutedSmall),
          ] else ...[
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '#${mine.i('rank')} ',
                    style: Ex.heading(size: 32, weight: FontWeight.w800),
                  ),
                  TextSpan(
                    text: 'of ${n(items.length)}',
                    style: Ex.text(size: 14, color: Ex.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${n(mine.i('points'))} points',
                    style: Ex.text(size: 13.5, weight: FontWeight.w700),
                  ),
                  TextSpan(text: ' · ${n(mine.i('reviews'))} reviews · ${n(mine.i('authored'))} authored', style: Ex.text(size: 13.5)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (above.isEmpty)
              Row(
                children: [
                  const Icon(Icons.emoji_events_outlined, size: 16, color: Ex.tealInk),
                  const SizedBox(width: 6),
                  Text('Nobody outranks you.', style: Ex.text(size: 13.5)),
                ],
              )
            else ...[
              Text(
                'Who outranks you',
                style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.muted),
              ),
              const SizedBox(height: 6),
              for (final r in above.skip(above.length > 5 ? above.length - 5 : 0))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox(width: 34, child: Text('#${r.i('rank')}', style: Ex.mutedSmall)),
                      Expanded(
                        child: Text(r.str('name'), style: Ex.text(size: 13.5), overflow: TextOverflow.ellipsis),
                      ),
                      Text('+${n(r.i('points') - mine.i('points'))}', style: Ex.mutedSmall),
                    ],
                  ),
                ),
              if (above.length > 5) Text('and ${n(above.length - 5)} more', style: Ex.mutedSmall),
            ],
          ],
        ],
      ),
    );
  }
}

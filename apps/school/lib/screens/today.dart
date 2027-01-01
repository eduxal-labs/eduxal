// Today: live numbers for the user's roles (glance.dart), then what needs them now. Phone: Now card, then stacked groups. Desktop: main list plus a right
// rail (your day, notices). Single page (guardians, staff with no role): child chips on top, the
// Needs you strip, then notices, with no bar.

import '../exams/duties.dart' show DutiesCard;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/shell.dart';
import '../data/snooze.dart' show isSnoozed, snoozeKinds;
import '../ui/snooze_button.dart';
import '../ui/today_items.dart';
import 'children.dart' as children;
import 'glance.dart';
import 'home_board.dart';
import '../env.dart';
import '../session.dart';
import 'routes.dart';
import 'school_tab.dart' as school;

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, this.single = false, this.showNeeds = false, this.onNeedsShown});

  /// Opened from the red number on the schools list: lead to what needs the person, as the pill does, once.
  final bool showNeeds;
  final VoidCallback? onNeedsShown;

  /// Guardian-only or no-role staff: one page with everything.
  final bool single;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final page = _page(context, s);
    return showNeeds ? _NeedsOnce(onShown: onNeedsShown, child: page) : page;
  }

  Widget _page(BuildContext context, SchoolCtx s) {
    return Ticker(
      builder: (context) => SchoolWatch<(TodayData, Lesson?, Lesson?, List<Lesson>, Glance?, Board?)>(
        // a reminder that wakes up (its day is over) comes back without anything else changing: the page is read again then
        key: ValueKey('today-${snoozeKinds.where((k) => isSnoozed(s.id, k)).length}'),
        tables: {...todayTables, ...glanceTables, if (!single) ...boardTables, 'slots', 'periods', 'timetables'},
        query: (db, s) {
          final day = myDay(db, s.access.liveTeaching.map((t) => t.allocation).toSet());
          final now = DateTime.now();
          final mins = now.hour * 60 + now.minute;
          final cur = day.where((l) => l.starts <= mins && mins < l.ends).firstOrNull;
          final next = day.where((l) => l.starts > mins).firstOrNull;
          final glance = single ? null : computeGlance(db, s, s.openSection);
          return (computeToday(db, s.access, cash: s.cash, invites: pendingInvites(), school: s.id), cur, next, day, glance, glance == null ? null : computeBoard(db, s, glance, s.openSection));
        },
        builder: (context, v) {
          final (data, cur, next, day, glance, board) = v;
          final wide = isWide(context);
          final hello = _greeting(s);
          List<Widget> rows(List<TodayItem> items) => [
            for (final it in items)
              Item(
                icon: it.icon,
                tint: it.tint,
                title: it.title,
                meta: it.meta,
                tag: it.tag,
                waiting: it.waiting,
                action: it.action,
                primary: it.primary,
                trailing: it.snooze == null ? null : SnoozeButton(item: it),
                onTap: () => openItem(context, it),
              ),
          ];
          final main = board != null
              ? _board(context, s, data, cur, next, glance!, board, rows)
              : <Widget>[
                  Heading(single ? s.name : 'Today', subtitle: hello),
                  if (single && s.access.hasChildren) ...[const SizedBox(height: 14), const children.ChildChips()],
                  const FirstRunTips(),
                  if (cur != null || next != null) ...[const SizedBox(height: 16), NowCard(current: cur, next: next)],
      const DutiesCard(),
                  if (glance != null && !glance.isEmpty) ...[const SizedBox(height: 16), GlanceView(glance: glance)],
                  Group(title: 'Not applied', children: rows(data.rejected)),
                  Group(title: 'Needs you', children: rows(data.needs)),
                  // a parent's page: the chosen child's numbers come before the stream of updates
                  if (single && s.access.hasChildren) const children.ChildSummary(),
                  Group(title: 'Updates', children: rows(data.updates)),
                  // nothing waiting and nothing to glance at: one quiet line, not a big card
                  if (data.empty && (glance == null || glance.isEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, size: 18, color: Tint.teal.fg),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Nothing needs you right now', style: Ex.text(size: 14, color: kMuted))),
                        ],
                      ),
                    ),
                ];
          final rail = <Widget>[
            if (day.isNotEmpty)
              Group(
                title: 'Your day',
                top: wide ? 0 : 22,
                children: [
                  for (final l in day)
                    Item(
                      icon: Icons.schedule,
                      tint: identical(l, cur) ? Tint.teal : Tint.muted,
                      title: l.title,
                      meta: '${hm(l.starts)} to ${hm(l.ends)}${l.room == null ? '' : ' · ${l.room}'}',
                      right: identical(l, cur)
                          ? 'Now'
                          : identical(l, next)
                          ? 'Next'
                          : null,
                      rightTint: identical(l, cur) ? Tint.teal : Tint.ink,
                      onTap: () => _openStream(context, l),
                    ),
                ],
              ),
            school.NoticesGroup(top: wide && day.isEmpty ? 0 : 22, limit: 4),
          ];
          return SectionPage(rail: wide || single ? rail : const [], children: wide || single ? main : [...main, ...rail.skip(day.isNotEmpty ? 1 : 0)]);
        },
      ),
    );
  }

  /// Home for anyone with sections: what needs them, a deck of live numbers, small numbers,
  /// set-up steps for a new school, the needs as cards, updates, then what happened lately.
  List<Widget> _board(BuildContext context, SchoolCtx s, TodayData data, Lesson? cur, Lesson? next, Glance glance, Board board, List<Widget> Function(List<TodayItem>) rows) {
    final needs = [...data.rejected, ...data.needs];
    final urgent = needs.where((n) => n.tint == Tint.red).length;
    final kids = Glance(kids: glance.kids, tiles: const []);
    return [
      Heading('Today', subtitle: _greeting(s)),
      const SizedBox(height: 6),
      NeedsPill(count: needs.length, urgent: urgent, onTap: needs.isEmpty ? null : () => openNeeds(context)),
      const FirstRunTips(),
      if (cur != null || next != null) ...[const SizedBox(height: 16), NowCard(current: cur, next: next)],
      if (!kids.isEmpty) ...[const SizedBox(height: 16), GlanceView(glance: kids)],
      if (board.tiles.isNotEmpty) ...[const SizedBox(height: 16), TileDeck(tiles: board.tiles)],
      if (board.minis.isNotEmpty) ...[const SizedBox(height: 12), MiniRow(minis: board.minis)],
      if (board.steps.isNotEmpty) ...[const SizedBox(height: 16), SetupCard(steps: board.steps, school: s.name)],
      BoardTitle('Needs you', count: needs.length),
      NeedCards(items: needs),
      Group(title: 'Updates', children: rows(data.updates)),
      if (board.events.isNotEmpty || board.tiles.isNotEmpty) ...[
        const BoardTitle('Lately'),
        Lately(events: board.events, empty: 'Admissions, payments, new people and notices from the last 30 days show here.'),
      ],
    ];
  }

  void _openStream(BuildContext context, Lesson l) {
    if (l.stream != null) {
      openItem(context, TodayItem(icon: Icons.class_, tint: Tint.ink, title: '', go: Go.stream, target: l.stream));
    }
  }
}

String _greeting(SchoolCtx s) {
  final now = DateTime.now();
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  return '${days[now.weekday - 1]} ${now.day} ${months[now.month - 1]}';
}

String hm(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

/// One lesson in the user's day, from the published timetable.
class Lesson {
  Lesson(this.title, this.starts, this.ends, this.room, this.stream);
  final String title;
  final int starts;
  final int ends;
  final String? room;
  final String? stream;
}

/// Today's lessons for the allocations this user teaches, from the published timetable.
List<Lesson> myDay(Db db, Set<String> allocations) {
  if (allocations.isEmpty) return const [];
  final wd = DateTime.now().weekday;
  final out = <Lesson>[];
  final rows = db.select(
    '''
    SELECT sl.allocation, a.member, sl.span, sl.room, p.starts, p.ends, p.position, p.schedule, sub.name AS subject, st.id AS stream, st.name AS sname, g.name AS grade
    FROM slots sl
    JOIN timetables t ON t.id = sl.timetable AND t.status = 1
    JOIN periods p ON p.id = sl.period
    JOIN allocations a ON a.id = sl.allocation
    LEFT JOIN subjects sub ON sub.id = a.subject
    LEFT JOIN streams st ON st.id = a.stream
    LEFT JOIN grades g ON g.id = st.grade
    WHERE sl.day = ?
    ORDER BY p.starts''',
    [wd],
  );
  // a joint lesson has a slot in each of its classes: for its teacher it is one lesson, with all the classes in its name
  final joint = <String, int>{};
  for (final r in rows) {
    if (!allocations.contains(hexOf(r['allocation']))) continue;
    var ends = (r['ends'] as int?) ?? 0;
    final span = (r['span'] as int?) ?? 1;
    if (span > 1) {
      final last = db.first('SELECT ends FROM periods WHERE schedule = ? AND kind = 0 AND position >= ? ORDER BY position LIMIT 1 OFFSET ?', [
        r['schedule'],
        r['position'],
        span - 1,
      ]);
      if (last != null) ends = last['ends'] as int;
    }
    final g = (r['grade'] as String?) ?? '';
    final stream = '${RegExp(r'\d+').firstMatch(g)?.group(0) ?? g} ${r['sname'] ?? ''}'.trim();
    if (r['member'] != null) {
      final key = '${hexOf(r['member'])}|${r['starts']}', at = joint[key];
      if (at != null) {
        final l = out[at];
        out[at] = Lesson('${l.title}, $stream', l.starts, l.ends, l.room, l.stream);
        continue;
      }
      joint[key] = out.length;
    }
    out.add(Lesson('${r['subject'] ?? 'Lesson'} · $stream', (r['starts'] as int?) ?? 0, ends, r['room'] as String?, hexOf(r['stream'])));
  }
  return out;
}

class NowCard extends StatelessWidget {
  const NowCard({super.key, this.current, this.next});
  final Lesson? current;
  final Lesson? next;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    final c = current;
    final pct = c == null ? 0.0 : ((mins - c.starts) / (c.ends - c.starts)).clamp(0.0, 1.0);
    final left = c != null
        ? '${c.ends - mins} min left'
        : next != null
        ? 'Starts in ${_dur(next!.starts - mins)}'
        : '';
    final title = c?.title ?? next!.title;
    final meta = c != null
        ? '${c.room ?? ''}${c.room == null ? '' : ' · '}until ${hm(c.ends)}'
        : '${next!.room ?? ''}${next!.room == null ? '' : ' · '}${hm(next!.starts)} to ${hm(next!.ends)}';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Ex.ink, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Ex.teal, borderRadius: BorderRadius.circular(Rad.badge)),
                child: Text(
                  c != null ? 'NOW' : 'NEXT',
                  style: Ex.text(size: 11.5, weight: FontWeight.w800, color: Ex.ink),
                ),
              ),
              const Spacer(),
              Text(
                left,
                style: Ex.text(size: 13, weight: FontWeight.w600, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: Ex.heading(size: 22, weight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(meta, style: Ex.text(size: 13.5, color: Colors.white70)),
          if (c != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: ExBar(value: pct, minHeight: 5, backgroundColor: Colors.white24, color: Ex.teal),
            ),
          ],
          if (c != null && next != null) ...[
            const SizedBox(height: 10),
            Text('Next: ${next!.title} · ${hm(next!.starts)}${next!.room == null ? '' : ' · ${next!.room}'}', style: Ex.text(size: 13, color: Colors.white70)),
          ],
        ],
      ),
    );
  }
}

String _dur(int m) => m >= 60 ? '${m ~/ 60} h ${m % 60} min' : '$m min';

/// Three short tips the first time someone opens a school; gone for good once dismissed.
class FirstRunTips extends StatefulWidget {
  const FirstRunTips({super.key});
  @override
  State<FirstRunTips> createState() => _FirstRunTipsState();
}

class _FirstRunTipsState extends State<FirstRunTips> {
  bool _shown = session.user.get('tips:done') == null && !demoMode;
  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();
    Widget tip(IconData i, String t) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, size: 18, color: Tint.teal.fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(t, style: Ex.text(size: 13.5, color: kBody, height: 1.4)),
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Getting started', style: Ex.text(size: 15, weight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: 'Got it',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  session.user.put('tips:done', '1');
                  setState(() => _shown = false);
                },
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          tip(LucideIcons.wifiOff, 'Everything works without internet. What you do sends when you are back online.'),
          tip(LucideIcons.search, 'Search finds people, classes and things to do, like "register" or "pay".'),
          tip(LucideIcons.bell, 'The bell keeps the last 7 days. Choose what it shows in your account.'),
        ],
      ),
    );
  }
}

/// Leads to what needs the person once, after the first frame of the page it sits in.
class _NeedsOnce extends StatefulWidget {
  const _NeedsOnce({required this.child, this.onShown});
  final Widget child;
  final VoidCallback? onShown;
  @override
  State<_NeedsOnce> createState() => _NeedsOnceState();
}

class _NeedsOnceState extends State<_NeedsOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onShown?.call();
      openNeeds(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

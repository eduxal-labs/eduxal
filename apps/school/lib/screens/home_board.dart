// The school Home, as rich as the Console's overview (Geek, Dec 21: "the console looks rich while
// the Eduxal feels empty"): what needs you as a pill, big picture tiles (number, ring, trend) in a
// carousel on phones and a grid on desktop, a row of small numbers, a set-up checklist while the
// school is new, the Needs you cards and what happened lately. Everything comes from what this
// person's roles let them see; a new school still gets a full page: every tile says what to do next.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Stat, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/days.dart';
import '../data/db.dart';
import '../data/people.dart';
import '../ui/charts.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/snooze_button.dart';
import '../ui/today_items.dart';
import 'children_data.dart' show todayUtc;
import 'glance.dart' show Glance, Stat;
import 'office_b_common.dart' show cashShort;
import 'office_fees.dart' show FeesData;
import 'office_students.dart' show studentRows;
import 'routes.dart' show openItem;

const boardTables = {
  'students',
  'staff',
  'memberships',
  'users',
  'payments',
  'notices',
  'streams',
  'terms',
  'structures',
  'channels',
  'timetables',
  'registers',
  'attendance',
  'placements',
  'invoices',
  'settlements',
  'roles',
};

/// One big tile: icon, label, a number, a ring beside it, a picture under it and one line.
class Tile {
  const Tile({required this.icon, required this.tint, required this.label, required this.value, required this.sub, this.side, this.picture, this.onTap});
  final IconData icon;
  final Tint tint;
  final String label;
  final String value;
  final String sub;
  final Widget? side;
  final Widget? picture;
  final VoidCallback? onTap;
}

/// One small number.
class Mini {
  const Mini(this.icon, this.tint, this.value, this.label, this.onTap);
  final IconData icon;
  final Tint tint;
  final String value;
  final String label;
  final VoidCallback? onTap;
}

class SetupStep {
  const SetupStep(this.title, this.meta, this.done, this.icon, this.onTap);
  final String title;
  final String meta;
  final bool done;
  final IconData icon;
  final VoidCallback onTap;
}

class Event {
  const Event(this.icon, this.tint, this.title, this.meta, this.at, {this.person, this.onTap});
  final IconData icon;
  final Tint tint;
  final String title;
  final String meta;
  final int at;
  final String? person;
  final VoidCallback? onTap;
}

class Board {
  Board(this.tiles, this.minis, this.steps, this.events);
  final List<Tile> tiles;
  final List<Mini> minis;
  final List<SetupStep> steps;
  final List<Event> events;
}

int _weekdaysBack(int days) {
  // the last [days] school days (the school's teaching days), oldest first, as UTC midnights
  final out = <int>[];
  var d = DateTime.fromMillisecondsSinceEpoch(todayUtc(), isUtc: true);
  while (out.length < days) {
    if (isSchoolDay(d)) out.insert(0, d.millisecondsSinceEpoch);
    d = d.subtract(const Duration(days: 1));
  }
  return out.first;
}

/// Builds the board from the school's rows on this device. [glance] supplies the teacher and care
/// numbers already worked out for Home; [open] opens a section.
Board computeBoard(Db db, SchoolCtx s, Glance glance, void Function(String key) open) {
  final a = s.access;
  final areas = {for (final x in a.officeAreas) x.key};
  final now = DateTime.now().millisecondsSinceEpoch;
  const day = 86400000;
  final tiles = <Tile>[];
  final minis = <Mini>[];

  if (areas.contains('students')) {
    final n = db.count('SELECT count(*) FROM students WHERE status = 0');
    final placed = db.count('SELECT count(DISTINCT p.student) FROM placements p JOIN students st ON st.id = p.student WHERE p."left" IS NULL AND st.status = 0');
    final girls = db.count('SELECT count(*) FROM students WHERE status = 0 AND gender = 1');
    final fresh = db.count('SELECT count(*) FROM students WHERE created > ?', [now - 30 * day]);
    final weeks = buckets([
      for (final r in db.select('SELECT created FROM students WHERE created > ?', [now - 56 * day])) (r['created'] as int?) ?? 0,
    ]);
    tiles.add(
      Tile(
        icon: LucideIcons.users,
        tint: Tint.teal,
        label: 'Students',
        value: '$n',
        sub: n == 0 ? 'Admit your first student' : (fresh > 0 ? '+$fresh admitted in 30 days' : '${n - placed == 0 ? 'All' : placed} in a class'),
        side: Donut(
          slices: [Slice(n - girls, Ex.ink2, 'Boys'), Slice(girls, Ex.teal, 'Girls')],
          center: Icon(LucideIcons.users, size: 16, color: Tint.teal.fg),
        ),
        picture: n == 0
            ? null
            : (weeks.any((w) => w > 0) ? Spark(values: weeks, color: Ex.teal, height: 34) : _legend([Slice(n - girls, Ex.ink2, 'Boys'), Slice(girls, Ex.teal, 'Girls')])),
        onTap: () => open('students'),
      ),
    );
    final noApp = studentRows(db).where((r) => r.inApp == 0).length;
    if (n > 0) minis.add(Mini(LucideIcons.userX, noApp > 0 ? Tint.amber : Tint.teal, '$noApp', 'No guardian in the app', () => open('students')));
    if (!a.online) {
      // attendance: registers record who was not present
      final since = _weekdaysBack(7);
      final days = <int>[
        for (final r in db.select('SELECT DISTINCT day FROM registers WHERE day >= ? ORDER BY day', [since])) r['day'] as int,
      ];
      final good = <int>[], bad = <int>[];
      for (final d in days) {
        final inReg = db.count('SELECT count(*) FROM placements p WHERE p."left" IS NULL AND p.stream IN (SELECT stream FROM registers WHERE day = ?)', [d]);
        final absent = db.count('SELECT count(*) FROM attendance WHERE day = ? AND status IN (0, 2, 3)', [d]);
        good.add(math.max(0, inReg - absent));
        bad.add(absent);
      }
      final today = todayUtc();
      final ti = days.indexOf(today);
      final present = ti < 0 ? null : good[ti], away = ti < 0 ? null : bad[ti];
      final pct = present == null || present + away! == 0 ? null : (present * 100 / (present + away)).round();
      tiles.add(
        Tile(
          icon: LucideIcons.calendarCheck,
          tint: (away ?? 0) > 0 ? Tint.amber : Tint.ink,
          label: 'Attendance today',
          value: pct == null ? '—' : '$pct%',
          sub: pct == null ? (n == 0 ? 'Registers start once students are in classes' : 'No registers taken yet today') : '${plural(away!, 'student')} not in today',
          side: pct == null
              ? null
              : Donut(
                  slices: [Slice(present!, Ex.teal, 'Present'), Slice(away!, const Color(0xFFE0A100), 'Away')],
                  center: Text('$pct%', style: Ex.text(size: 11.5, weight: FontWeight.w700)),
                ),
          picture: days.length < 2 ? null : DayBars(good: good, bad: bad, height: 34),
          onTap: () => open('students'),
        ),
      );
    }
  }

  if (a.online && a.anywhere('settings', 'online')) {
    final classes = db.count('SELECT count(*) FROM streams WHERE subject IS NOT NULL AND closed IS NULL');
    final untaught = db.count('SELECT count(*) FROM streams s WHERE s.subject IS NOT NULL AND s.closed IS NULL AND NOT EXISTS (SELECT 1 FROM allocations a WHERE a.stream = s.id AND a.teacher IS NOT NULL)');
    final waiting = db.count('SELECT count(*) FROM enrolments WHERE status = 0');
    tiles.add(
      Tile(
        icon: LucideIcons.monitorPlay,
        tint: untaught > 0 ? Tint.amber : Tint.teal,
        label: 'Online classes',
        value: '$classes',
        sub: untaught > 0 ? '$untaught still without a teacher' : (classes == 0 ? 'Made as soon as students and a teacher match' : 'Every class has a teacher'),
        side: Donut(
          slices: [Slice(classes - untaught, Ex.teal, 'Running'), Slice(untaught, const Color(0xFFE0A100), 'No teacher yet')],
          center: Icon(LucideIcons.monitorPlay, size: 16, color: Tint.teal.fg),
        ),
        onTap: () => open('online'),
      ),
    );
    minis.add(Mini(LucideIcons.hourglass, waiting > 0 ? Tint.amber : Tint.muted, '$waiting', 'Waiting for a class', () => open('online')));
  }

  if (areas.contains('fees')) {
    final f = FeesData(db);
    final weeks = List<int>.filled(8, 0);
    final end = DateTime.now().millisecondsSinceEpoch;
    for (final r in db.select('SELECT amount, paid FROM payments WHERE status != 2 AND paid > ?', [end - 56 * day])) {
      final back = (end - ((r['paid'] as int?) ?? end)) ~/ (7 * day);
      if (back >= 0 && back < 8) weeks[7 - back] += ((r['amount'] as int?) ?? 0) ~/ 100;
    }
    final paid = math.max(0, f.billed - f.outstanding);
    tiles.add(
      Tile(
        icon: LucideIcons.wallet,
        tint: Tint.teal,
        label: 'Fees collected',
        value: cashShort(s, f.collected),
        sub: f.billed == 0 ? 'Publish a fee structure to bill students' : '${(paid * 100 / f.billed).round()}% of ${cashShort(s, f.billed)} billed',
        side: Donut(
          slices: [Slice(paid, Ex.teal, 'Paid'), Slice(f.outstanding, Ex.red, 'Owed')],
          center: f.billed == 0
              ? Icon(LucideIcons.wallet, size: 16, color: Tint.teal.fg)
              : Text('${(paid * 100 / f.billed).round()}%', style: Ex.text(size: 11.5, weight: FontWeight.w700)),
        ),
        picture: weeks.any((w) => w > 0)
            ? Spark(values: weeks, color: Ex.teal, height: 34)
            : (f.billed == 0 ? null : _legend([Slice(paid, Ex.teal, 'Paid'), Slice(f.outstanding, Ex.red, 'Owed')], (v) => cashShort(s, v.toInt()))),
        onTap: () => open('fees'),
      ),
    );
    minis.add(
      Mini(
        LucideIcons.hourglass,
        f.outstanding > 0 ? Tint.amber : Tint.muted,
        cashShort(s, f.outstanding),
        f.owingStudents == 0 ? 'Owed' : 'Owed by ${plural(f.owingStudents, 'student')}',
        () => open('fees'),
      ),
    );
  }

  if (areas.contains('people')) {
    final active = db.count('SELECT count(*) FROM memberships WHERE status = 1');
    final invited = db.count('SELECT count(*) FROM memberships WHERE status = 0');
    final staff = db.count('SELECT count(*) FROM staff WHERE status != 2') + db.count(ownersWithoutStaffCount);
    final weeks = buckets([
      for (final r in db.select('SELECT created FROM memberships WHERE status = 1 AND created > ?', [now - 56 * day])) (r['created'] as int?) ?? 0,
    ]);
    tiles.add(
      Tile(
        icon: LucideIcons.idCard,
        tint: Tint.ink,
        label: 'People',
        value: '$active',
        sub: invited > 0 ? '${plural(invited, 'invite')} not accepted yet' : (staff <= 1 ? 'Invite your teachers and staff' : '${plural(staff, 'member')} of staff'),
        side: Donut(
          slices: [Slice(active, Ex.teal, 'Joined'), Slice(invited, Ex.ink2, 'Invited')],
          center: Icon(LucideIcons.idCard, size: 16, color: Tint.ink.fg),
        ),
        picture: invited > 0
            ? _legend([Slice(active, Ex.teal, 'Joined'), Slice(invited, Ex.ink2, 'Invited')])
            : (weeks.any((w) => w > 0) ? Spark(values: weeks, color: Ex.ink2, height: 34) : null),
        onTap: () => open('people'),
      ),
    );
  }

  // the teacher's and care numbers Home already works out
  // plain counts become small cards next to the big ones; with no big ones they carry the deck
  final rich = tiles.length;
  final plain = <Mini>[];
  for (final t in glance.tiles) {
    if (const {'Students', 'Fees collected', 'Outstanding', 'Staff'}.contains(t.label)) continue;
    if (t.ring == null && rich > 0) {
      plain.add(Mini(t.icon, t.tint, t.value, t.label, t.onTap ?? () {}));
    } else {
      tiles.add(_fromStat(t));
    }
  }
  minis.insertAll(0, plain);

  // small numbers
  final classes = db.count('SELECT count(*) FROM streams WHERE closed IS NULL');
  if (areas.contains('terms') || a.hasClasses)
    minis.add(
      Mini(LucideIcons.school, Tint.ink, '$classes', a.hasClasses && !areas.contains('terms') ? 'Classes here' : 'Classes', () => open(a.hasClasses ? 'classes' : 'terms')),
    );
  final live = db.count('SELECT count(*) FROM notices WHERE published IS NOT NULL AND (expires IS NULL OR expires > ?)', [now]);
  minis.add(
    Mini(LucideIcons.megaphone, live > 0 ? Tint.teal : Tint.muted, '$live', live == 1 ? 'Notice up' : 'Notices up', () => open(areas.contains('notices') ? 'notices' : 'school')),
  );
  final term = db.first('SELECT name, ends FROM terms WHERE starts <= ? AND ends >= ? ORDER BY starts DESC LIMIT 1', [now, now]);
  if (term != null) {
    final left = (((term['ends'] as int?) ?? now) - now) ~/ (7 * day);
    minis.add(Mini(LucideIcons.calendarDays, Tint.ink, '$left', 'Weeks left in ${term['name'] ?? 'term'}', () => open(areas.contains('terms') ? 'terms' : 'school')));
  } else if (areas.contains('terms')) {
    minis.add(Mini(LucideIcons.calendarDays, Tint.amber, '—', 'No term running', () => open('terms')));
  }
  if (areas.contains('roles')) {
    minis.add(Mini(LucideIcons.keyRound, Tint.muted, '${db.count('SELECT count(*) FROM roles WHERE enabled = 1')}', 'Roles in use', () => open('roles')));
  }

  return Board(tiles, minis, _steps(db, s, areas, open), _events(db, s, areas));
}

Tile _fromStat(Stat t) => Tile(
  icon: t.icon,
  tint: t.tint,
  label: t.label,
  value: t.value,
  sub: t.note ?? '',
  side: t.ring == null ? null : Donut(slices: [Slice(t.ring!, t.tint.fg, ''), Slice(1 - t.ring!, Ex.paper3, '')]),
  onTap: t.onTap,
);

/// Getting a new school ready, in order; only steps this person can do. Gone once all are done.
List<SetupStep> _steps(Db db, SchoolCtx s, Set<String> areas, void Function(String) open) {
  final a = s.access;
  final out = <SetupStep>[
    if (a.anywhere('terms', 'year'))
      SetupStep('Create the academic year', 'Its terms, for registers, fees and reports', db.count('SELECT count(*) FROM terms') > 0, LucideIcons.calendarDays, () => open('academics')),
    if (a.anywhere('streams', 'create'))
      SetupStep('Add your classes', 'Grades and their streams', db.count('SELECT count(*) FROM streams') > 0, LucideIcons.school, () => open('terms')),
    if (a.anywhere('students', 'admit'))
      SetupStep('Admit students', 'Guardians are invited in the same step', db.count('SELECT count(*) FROM students') > 0, LucideIcons.userPlus, () => open('students')),
    if (a.anywhere('staff', 'add'))
      SetupStep('Invite your staff', 'Teachers, bursar, nurse and others', db.count('SELECT count(*) FROM memberships') > 1, LucideIcons.idCard, () => open('people')),
    if (a.anywhere('structures', 'publish'))
      SetupStep('Publish fees', 'Students are billed by themselves', db.count('SELECT count(*) FROM structures WHERE status >= 1') > 0, LucideIcons.wallet, () => open('fees/structures')),
    if (a.anywhere('channels', 'manage'))
      SetupStep('Add your paybill or till', 'Parents pay by M-Pesa and it is matched', db.count('SELECT count(*) FROM channels') > 0, LucideIcons.smartphone, () => open('school/mpesa')),
    if (a.anywhere('timetables', 'publish'))
      SetupStep(
        'Publish a timetable',
        'Eduxal builds it from your lessons',
        db.count('SELECT count(*) FROM timetables WHERE status = 1') > 0,
        LucideIcons.layoutGrid,
        () => open('terms'),
      ),
  ];
  return out.every((x) => x.done) ? const [] : out;
}

/// What happened lately, newest first, from the rows this person can see.
List<Event> _events(Db db, SchoolCtx s, Set<String> areas) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final since = now - 30 * 86400000;
  final out = <Event>[];
  for (final r in db.select('SELECT name, created FROM students WHERE created > ? ORDER BY created DESC LIMIT 6', [since])) {
    out.add(Event(LucideIcons.userPlus, Tint.teal, '${r['name']} admitted', 'Student', (r['created'] as int?) ?? 0, person: r['name'] as String?));
  }
  if (areas.contains('people') || s.access.owner) {
    for (final r in db.select(
      'SELECT u.name, m.updated, m.status FROM memberships m JOIN users u ON u.id = m.user WHERE m.updated > ? AND m.status IN (0, 1) ORDER BY m.updated DESC LIMIT 6',
      [since],
    )) {
      out.add(
        Event(
          LucideIcons.idCard,
          Tint.ink,
          r['status'] == 1 ? '${r['name']} joined' : '${r['name']} was invited',
          r['status'] == 1 ? 'Staff or family' : 'Invite sent',
          (r['updated'] as int?) ?? 0,
          person: r['name'] as String?,
        ),
      );
    }
  }
  for (final r in db.select(
    'SELECT p.amount, p.paid, p.method, st.name FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.status != 2 AND p.paid > ? ORDER BY p.paid DESC LIMIT 6',
    [since],
  )) {
    out.add(
      Event(
        LucideIcons.wallet,
        Tint.teal,
        '${cashShort(s, (r['amount'] as int?) ?? 0)} paid',
        [r['name'], r['method'] == 1 ? 'M-Pesa' : null].whereType<String>().join(' · '),
        (r['paid'] as int?) ?? 0,
      ),
    );
  }
  for (final r in db.select('SELECT title, published FROM notices WHERE published > ? ORDER BY published DESC LIMIT 4', [since])) {
    out.add(Event(LucideIcons.megaphone, Tint.ink, '${r['title']}', 'Notice', (r['published'] as int?) ?? 0));
  }
  out.sort((x, y) => y.at.compareTo(x.at));
  return out.take(6).toList();
}

Widget _legend(List<Slice> slices, [String Function(num)? fmt]) =>
    Wrap(spacing: 14, runSpacing: 4, children: [for (final x in slices.where((x) => x.value > 0)) LegendDot(x.color, '${x.label} ${fmt == null ? x.value : fmt(x.value)}')]);

// ---------- widgets ----------

/// "2 things need you" / "All clear today", with a slow pulse.
///
/// With something waiting it is a button (an arrow, a ripple, a label for screen readers): [onTap] opens the one thing,
/// or the list of them. "All clear today" stays plain.
class NeedsPill extends StatelessWidget {
  const NeedsPill({super.key, required this.count, this.urgent = 0, this.onTap});
  final int count;
  final int urgent;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final tone = count == 0 ? Tint.teal : (urgent > 0 ? Tint.red : Tint.amber);
    final words = count == 0 ? 'All clear today' : '${plural(count, 'thing')} need${count == 1 ? 's' : ''} you${urgent > 0 ? ' · $urgent urgent' : ''}';
    final live = count > 0 && onTap != null;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Pulse(color: tone.fg),
        const SizedBox(width: 8),
        Flexible(
          child: Text(words, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: tone.fg)),
        ),
        if (live) ...[const SizedBox(width: 6), Icon(LucideIcons.arrowRight, size: 15, color: tone.fg)],
      ],
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        button: live,
        excludeSemantics: live,
        label: live ? (count == 1 ? '$words. Open it' : '$words. Show the list') : null,
        onTap: live ? onTap : null,
        child: Material(
          color: tone.bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('needsPill'),
            onTap: live ? onTap : null,
            child: Padding(padding: EdgeInsets.fromLTRB(10, 7, live ? 11 : 14, 7), child: row),
          ),
        ),
      ),
    );
  }
}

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

/// Big type makes a tile taller, so nothing is cut off (1 at normal size).
double _grow(BuildContext context) => (MediaQuery.textScalerOf(context).scale(14) / 14 - 1).clamp(0.0, 1.5) * 74;

/// The big tiles: a carousel on phones (the next one peeks in), a grid on desktop.
class TileDeck extends StatefulWidget {
  const TileDeck({super.key, required this.tiles, this.compact = false});
  final List<Tile> tiles;

  /// Phones only: short tiles (no picture) that leave room for what is under them. Home never sets it.
  final bool compact;
  @override
  State<TileDeck> createState() => _TileDeckState();
}

class _TileDeckState extends State<TileDeck> {
  late final _page = PageController(viewportFraction: widget.compact ? 0.62 : 0.84);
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
  Widget build(BuildContext context) {
    final tiles = widget.tiles;
    if (isWide(context)) {
      return LayoutBuilder(
        builder: (context, c) {
          final cols = (c.maxWidth / 280).floor().clamp(1, math.min(3, tiles.length));
          final w = (c.maxWidth - 16 * (cols - 1)) / cols;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final (i, t) in tiles.indexed)
                SizedBox(
                  width: w,
                  child: Reveal(
                    delay: Duration(milliseconds: 60 * i),
                    child: _TileCard(t: t),
                  ),
                ),
            ],
          );
        },
      );
    }
    final compact = widget.compact;
    final grow = _grow(context);
    if (tiles.length == 1) return _TileCard(t: tiles.first, compact: compact);
    return Column(
      children: [
        SizedBox(
          height: (compact ? 138 : 212) + grow,
          child: PageView.builder(
            controller: _page,
            padEnds: false,
            clipBehavior: Clip.none,
            itemCount: tiles.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 12, 8),
              child: Reveal(
                delay: Duration(milliseconds: 70 * i),
                child: _TileCard(t: tiles[i], compact: compact),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < tiles.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: (_at - i).abs() < 0.5 ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(color: (_at - i).abs() < 0.5 ? Ex.ink : const Color(0xFFD5D9E2), borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ],
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard({required this.t, this.compact = false});
  final Tile t;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final tone = t.tint == Tint.muted ? Tint.ink : t.tint;
    final number = Ex.heading(size: 32, weight: FontWeight.w800, color: t.tint == Tint.teal ? Tint.teal.fg : Ex.ink).copyWith(letterSpacing: -0.8, height: 1.05);
    return Container(
      height: (compact ? 124 : 196) + _grow(context),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kCardBorder),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: t.onTap,
          child: Padding(
            padding: compact ? const EdgeInsets.fromLTRB(14, 12, 14, 10) : const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(10)),
                      child: Icon(t.icon, size: 17, color: tone.fg),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kMuted),
                      ),
                    ),
                    const Icon(LucideIcons.arrowUpRight, size: 16, color: Color(0xFFB4BAC6)),
                  ],
                ),
                SizedBox(height: compact ? 6 : 12),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(t.value, maxLines: 1, style: number),
                      ),
                    ),
                    if (t.side != null) ...[const SizedBox(width: 10), t.side!],
                  ],
                ),
                const Spacer(),
                if (!compact) ?t.picture,
                SizedBox(height: compact ? 2 : 6),
                Text(
                  t.sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ex.text(size: 12.5, color: kMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small numbers, three to a row on phones.
class MiniRow extends StatelessWidget {
  const MiniRow({super.key, required this.minis, this.strip = false});
  final List<Mini> minis;

  /// On phones: one low row that scrolls sideways when there are more than three, never a second row (the pages of facilities; Home keeps rows).
  final bool strip;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final list = minis.take(6).toList();
    return LayoutBuilder(
      builder: (context, c) {
        final gap = wide ? 16.0 : 10.0;
        if (strip && !wide && list.length > 3) {
          // a little of the fourth shows, so it is plain that there is more
          final each = (c.maxWidth - gap * 3) / 3.25;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, m) in list.indexed) ...[if (i > 0) SizedBox(width: gap), SizedBox(width: each, child: _MiniCard(m: m, stacked: true))],
              ],
            ),
          );
        }
        final cols = wide ? (c.maxWidth / 180).floor().clamp(1, list.length) : list.length.clamp(1, 3);
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, m) in list.indexed)
              SizedBox(
                width: w,
                child: Reveal(
                  delay: Duration(milliseconds: 150 + 60 * i),
                  child: _MiniCard(m: m, stacked: !wide),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.m, required this.stacked});
  final Mini m;
  final bool stacked;
  @override
  Widget build(BuildContext context) {
    final tone = m.tint == Tint.muted ? Tint.ink : m.tint;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kCardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: m.onTap,
        child: Padding(
          padding: EdgeInsets.all(stacked ? 11 : 14),
          child: Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Container(
                width: stacked ? 28 : 38,
                height: stacked ? 28 : 38,
                decoration: BoxDecoration(color: m.tint == Tint.muted ? const Color(0xFFEEF0F4) : tone.bg, borderRadius: BorderRadius.circular(stacked ? 10 : 12)),
                child: Icon(m.icon, size: stacked ? 15 : 18, color: m.tint == Tint.muted ? kMuted : tone.fg),
              ),
              SizedBox(width: 12, height: stacked ? 6 : 0),
              _flex(
                stacked,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(m.value, maxLines: 1, style: Ex.heading(size: 22, weight: FontWeight.w800)),
                    ),
                    SizedBox(
                      height: stacked ? 34 : null,
                      child: Text(
                        m.label,
                        maxLines: stacked ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ex.text(size: 12.5, color: kMuted, height: 1.3),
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

  // stacked cards sit in a scrolling column, so they must not flex
  static Widget _flex(bool stacked, Widget child) => stacked ? child : Expanded(child: child);
}

/// A section title as on the Console: bold, with a count badge or a link at the right.
class BoardTitle extends StatelessWidget {
  const BoardTitle(this.text, {super.key, this.count, this.link, this.onLink});
  final String text;
  final int? count;
  final String? link;
  final VoidCallback? onLink;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: Ex.heading(size: 20, weight: FontWeight.w800)),
        ),
        if (count != null && count! > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(color: Ex.ink, borderRadius: BorderRadius.circular(Rad.badge)),
            child: Text(
              '$count',
              style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.white),
            ),
          ),
        if (link != null)
          TextButton(
            onPressed: onLink,
            style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Text(link!),
          ),
      ],
    ),
  );
}

/// Getting the school ready: progress, then each step (done ones ticked).
class SetupCard extends StatelessWidget {
  const SetupCard({super.key, required this.steps, required this.school});
  final List<SetupStep> steps;
  final String school;
  @override
  Widget build(BuildContext context) {
    final done = steps.where((x) => x.done).length;
    final next = steps.where((x) => !x.done).firstOrNull;
    return Container(
      margin: const EdgeInsets.only(top: 22),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Row(
              children: [
                Donut(
                  size: 46,
                  stroke: 5,
                  slices: [Slice(done, Ex.teal, 'Done'), Slice(steps.length - done, const Color(0xFFEEF0F4), 'To do')],
                  center: Text('$done/${steps.length}', style: Ex.text(size: 11.5, weight: FontWeight.w700)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Get $school ready',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ex.heading(size: 17, weight: FontWeight.w700),
                      ),
                      Text(next == null ? 'All set' : 'Next: ${next.title.toLowerCase()}', style: Ex.text(size: 13, color: kMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final (i, x) in steps.indexed)
            InkWell(
              onTap: x.onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 11, 14, 11),
                decoration: BoxDecoration(
                  border: i == 0 ? null : const Border(top: BorderSide(color: Color(0xFFF0F1F4))),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: x.done ? Tint.teal.fg : Colors.transparent,
                        border: x.done ? null : Border.all(color: const Color(0xFFCDD2DC), width: 1.6),
                      ),
                      child: x.done ? const Icon(LucideIcons.check, size: 15, color: Colors.white) : Icon(x.icon, size: 13, color: kMuted),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            x.title,
                            style: Ex.text(
                              size: 14.5,
                              weight: FontWeight.w600,
                              color: x.done ? kMuted : Ex.ink,
                            ).copyWith(decoration: x.done ? TextDecoration.lineThrough : null, decorationColor: kMuted),
                          ),
                          if (!x.done) Text(x.meta, style: Ex.text(size: 12.5, color: kMuted)),
                        ],
                      ),
                    ),
                    if (identical(x, next))
                      Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(color: Ex.ink, shape: BoxShape.circle),
                        child: const Icon(LucideIcons.arrowRight, size: 15, color: Colors.white),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Needs you as the Console shows it: a coloured stripe, an icon, the line, an arrow.
class NeedCards extends StatefulWidget {
  const NeedCards({super.key, required this.items, this.emptyText = 'All clear. Nothing is waiting on you right now.', this.limit = 5});
  final List<TodayItem> items;
  final String? emptyText;

  /// Cards shown before "Show all"; the rest open in place.
  final int limit;
  @override
  State<NeedCards> createState() => _NeedCardsState();
}

class _NeedCardsState extends State<NeedCards> {
  bool _all = false;
  @override
  Widget build(BuildContext context) {
    final emptyText = widget.emptyText;
    final hidden = _all ? 0 : math.max(0, widget.items.length - widget.limit);
    final items = hidden == 0 ? widget.items : widget.items.take(widget.limit).toList();
    if (items.isEmpty) {
      if (emptyText == null) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Icon(LucideIcons.circleCheck, color: Tint.teal.fg),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                emptyText,
                style: Ex.text(size: 14.5, weight: FontWeight.w600, color: Tint.teal.fg),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, x) in items.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Reveal(
              delay: Duration(milliseconds: 150 + 40 * i),
              child: _NeedCard(it: x),
            ),
          ),
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Material(
              color: Ex.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: kCardBorder),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _all = true),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Show $hidden more', style: Ex.text(size: 14, weight: FontWeight.w600)),
                      const SizedBox(width: 6),
                      const Icon(LucideIcons.chevronDown, size: 16, color: Ex.ink),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({required this.it});
  final TodayItem it;
  @override
  Widget build(BuildContext context) {
    final tone = it.tint == Tint.muted ? Tint.ink : it.tint;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kCardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openItem(context, it),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                margin: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: tone.fg,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(it.icon, size: 20, color: tone.fg),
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
                      Text(it.title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                      if (it.meta.isNotEmpty || it.tag != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          [if (it.tag != null) it.tag!, if (it.meta.isNotEmpty) it.meta].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Ex.text(size: 13, color: kMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (it.snooze != null) SnoozeButton(item: it),
              Padding(
                padding: EdgeInsets.only(left: it.snooze != null ? 0 : 14, right: 14),
                child: Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: Color(0xFFEEF0F4), shape: BoxShape.circle),
                    child: const Icon(LucideIcons.arrowRight, size: 16, color: Ex.ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What happened lately: avatar or icon, the line, how long ago.
class Lately extends StatelessWidget {
  const Lately({super.key, required this.events, required this.empty});
  final List<Event> events;
  final String empty;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kCardBorder),
    ),
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      children: [
        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(LucideIcons.activity, size: 18, color: kMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(empty, style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
                ),
              ],
            ),
          ),
        for (final (i, e) in events.indexed)
          Reveal(
            delay: Duration(milliseconds: 220 + 50 * i),
            child: InkWell(
              onTap: e.onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  border: i == events.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF0F1F4))),
                ),
                child: Row(
                  children: [
                    if (e.person != null)
                      Initials(name: e.person!, size: 34)
                    else
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(color: e.tint.bg, shape: BoxShape.circle),
                        child: Icon(e.icon, size: 16, color: e.tint.fg),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ex.text(size: 14.5, weight: FontWeight.w500),
                          ),
                          if (e.meta.isNotEmpty)
                            Text(
                              e.meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ex.text(size: 12.5, color: kMuted),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(ago(e.at), style: Ex.text(size: 12.5, color: kMuted)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

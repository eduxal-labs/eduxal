// Home "at a glance": a few live numbers picked from what this person is at the school. A parent
// sees each child (attendance, fees, latest mark); a teacher their day and marking; an owner or
// office staff the school's numbers (students, present today, fees, sick bay, incidents). Roles
// combine: an owner who teaches and has children sees all three, most personal first.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart' show bytesOf;
import '../data/people.dart';
import '../online/online_data.dart' show lessonsOf, studentLessons, takingOf, whenShort, whenWords;
import '../ui/kit.dart';
import '../ui/photo.dart';
import '../ui/scope.dart';
import 'children.dart' as children;
import 'children_data.dart';
import 'classes_data.dart' as cls;
import 'office_b_common.dart' show cashShort;
import 'office_fees.dart' show FeesData;
import 'today.dart' show myDay, hm;

const glanceTables = {
  'students',
  'placements',
  'guardians',
  'attendance',
  'registers',
  'invoices',
  'payments',
  'settlements',
  'items',
  'waivers',
  'answers',
  'attempts',
  'assessments',
  'visits',
  'incidents',
  'slots',
  'periods',
  'timetables',
  'staff',
  'memberships',
  'streams',
  'terms',
};

class KidGlance {
  KidGlance(this.kid, this.att, this.balance, this.last);
  final Kid kid;
  final Attendance att;
  final int balance;
  final Work? last;
}

/// One stat card: label, big number, a line under it, an optional ring (0..1) and where it opens.
class Stat {
  const Stat(this.label, this.value, {required this.icon, this.note, this.tint = Tint.muted, this.ring, this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final String? note;
  final Tint tint;
  final double? ring;
  final VoidCallback? onTap;
}

class Glance {
  Glance({required this.kids, required this.tiles});
  final List<KidGlance> kids;
  final List<Stat> tiles;
  bool get isEmpty => kids.isEmpty && tiles.isEmpty;
}

/// Computes the glance. [open] opens a section; tiles tap through to where the number comes from.
Glance computeGlance(Db db, SchoolCtx s, void Function(String key) open) {
  final a = s.access;
  final kids = <KidGlance>[];
  if (a.hasChildren) {
    final term = currentTerm(db);
    for (final k in kidsOf(db, s)) {
      final inv = invoicesOf(db, k);
      kids.add(KidGlance(k, attendanceOf(db, k, term), inv.fold(0, (x, i) => x + i.balance), resultsOf(db, k).firstOrNull));
    }
  }
  final tiles = <Stat>[];
  final now = DateTime.now();

  // teaching: the day and the marking
  if (a.online && a.teacher) {
    final end = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;
    final day = [for (final l in lessonsOf(db, where: 'm.teacher = ? AND m.status <> 4', args: [bytesOf(a.me)], limit: 50)) if (l.starts < end) l];
    tiles.add(
      Stat(
        'Lessons today',
        '${day.length}',
        icon: LucideIcons.video,
        note: day.isEmpty ? 'No more lessons today' : 'Next: ${day.first.subject.name}, ${whenWords(day.first.starts)}',
        tint: Tint.ink,
        onTap: () => open('lessons'),
      ),
    );
  } else if (a.hasClasses) {
    final day = myDay(db, a.liveTeaching.map((t) => t.allocation).toSet());
    final mins = now.hour * 60 + now.minute;
    final next = day.where((l) => l.ends > mins).firstOrNull;
    tiles.add(
      Stat(
        'Lessons today',
        '${day.length}',
        icon: LucideIcons.bookOpen,
        note: day.isEmpty
            ? 'No lessons today'
            : next == null
            ? 'All done for today'
            : '${next.starts <= mins ? 'Now' : 'Next'}: ${next.title} ${hm(next.starts)}',
        tint: Tint.ink,
        onTap: () => open('classes'),
      ),
    );
  }
  if (a.hasClasses) {
    final unsure = cls.works(db, a).fold<int>(0, (n, w) => n + w.unsure);
    tiles.add(
      Stat(
        'To review',
        '$unsure',
        icon: LucideIcons.clipboardCheck,
        note: unsure == 0 ? 'No marks waiting' : 'Marks the AI was unsure about',
        tint: unsure > 0 ? Tint.amber : Tint.muted,
        onTap: () => open('classes'),
      ),
    );
  }

  // the school's numbers, only where this person can see them
  final areas = {for (final x in a.officeAreas) x.key};
  if (areas.contains('students')) {
    final n = db.count('SELECT count(*) FROM students WHERE status = 0');
    // registers record only who was not present: present = students in the classes registered
    // today minus those marked absent
    final day = todayUtc();
    final inRegistered = db.count('SELECT count(*) FROM placements p WHERE p."left" IS NULL AND p.stream IN (SELECT stream FROM registers WHERE day = ?)', [day]);
    final absent = db.count('SELECT count(*) FROM attendance WHERE day = ? AND status IN (0, 2, 3)', [day]);
    tiles.add(
      Stat(
        'Students',
        '$n',
        icon: LucideIcons.users,
        tint: Tint.teal,
        ring: inRegistered == 0 ? null : (inRegistered - absent).clamp(0, inRegistered) / inRegistered,
        note: inRegistered == 0 ? 'No registers yet today' : '${((inRegistered - absent).clamp(0, inRegistered) * 100 / inRegistered).round()}% present today',
        onTap: () => open('students'),
      ),
    );
  }
  if (areas.contains('fees')) {
    final f = FeesData(db);
    final pct = f.billed == 0 ? 0 : (f.collected * 100 / f.billed).round();
    tiles.add(
      Stat(
        'Fees collected',
        cashShort(s, f.collected),
        icon: LucideIcons.wallet,
        ring: f.billed == 0 ? null : (f.collected / f.billed).clamp(0, 1).toDouble(),
        note: f.billed == 0 ? 'Nothing billed yet' : '$pct% of ${cashShort(s, f.billed)}',
        tint: Tint.teal,
        onTap: () => open('fees'),
      ),
    );
    tiles.add(
      Stat(
        'Outstanding',
        cashShort(s, f.outstanding),
        icon: LucideIcons.hourglass,
        ring: f.billed == 0 ? null : (f.outstanding / f.billed).clamp(0, 1).toDouble(),
        note: plural(f.owingStudents, 'student'),
        tint: f.outstanding > 0 ? Tint.amber : Tint.muted,
        onTap: () => open('fees'),
      ),
    );
  }
  if (areas.contains('health') && !a.online) {
    final bay = db.count('SELECT count(*) FROM visits WHERE outcome = 3');
    tiles.add(Stat('Sick bay', '$bay', icon: LucideIcons.heartPulse, note: bay == 0 ? 'Nobody resting now' : 'Resting now', tint: bay > 0 ? Tint.red : Tint.muted, onTap: () => open('health')));
  }
  if (areas.contains('discipline') && a.anywhere('incidents', 'decide')) {
    final open0 = db.count('SELECT count(DISTINCT event) FROM incidents WHERE status = 0 AND action IS NULL');
    tiles.add(
      Stat('Incidents', '$open0', icon: LucideIcons.flag, note: open0 == 0 ? 'Nothing to decide' : 'Waiting for a decision', tint: open0 > 0 ? Tint.red : Tint.muted, onTap: () => open('discipline')),
    );
  }
  if (areas.contains('people') && tiles.length < 6) {
    final staff = db.count('SELECT count(*) FROM staff st LEFT JOIN memberships m ON m.user = st.user WHERE m.status IS NULL OR m.status = 1') + db.count(ownersWithoutStaffCount);
    tiles.add(Stat('Staff', '$staff', icon: LucideIcons.idCard, tint: Tint.ink, note: 'At ${s.name}', onTap: () => open('people')));
  }
  return Glance(kids: kids, tiles: tiles.take(6).toList());
}

/// The home's top block: each child, then the number tiles.
/// Phones: each child, then the stats, as snapping carousels (the next card peeks in, dots
/// underneath), like the Console's overview. Desktop: grids.
class GlanceView extends StatelessWidget {
  const GlanceView({super.key, required this.glance});
  final Glance glance;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final kids = [for (final k in glance.kids) _KidCard(k: k, s: s)];
    final stats = [for (final t in glance.tiles) _StatCard(t: t)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kids.isNotEmpty) wide ? _Grid(kids, min: 260) : Carousel(height: 132, fraction: 0.88, children: kids),
        if (kids.isNotEmpty && stats.isNotEmpty) const SizedBox(height: 12),
        if (stats.isNotEmpty) wide ? _Grid([for (final c in stats) SizedBox(height: 140, child: c)], min: 220) : Carousel(height: 158, fraction: 0.72, children: stats),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.children, {required this.min});
  final List<Widget> children;
  final double min;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final most = ((box.maxWidth + 12) / (min + 12)).floor().clamp(1, 4);
      // the column count that leaves the fewest empty slots (6 cards make 3 + 3)
      var per = most;
      for (var c = most; c >= 2; c--) {
        if ((c - children.length % c) % c < (per - children.length % per) % per) per = c;
      }
      per = per.clamp(1, children.length);
      final w = (box.maxWidth - (per - 1) * 12) / per;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final c in children) SizedBox(width: w, child: c)],
      );
    },
  );
}

/// A snapping row of cards with page dots; one card fills the width.
class Carousel extends StatefulWidget {
  const Carousel({super.key, required this.children, required this.height, this.fraction = 0.85});
  final List<Widget> children;
  final double height;
  final double fraction;
  @override
  State<Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<Carousel> {
  late final _ctrl = PageController(viewportFraction: widget.children.length == 1 ? 1 : widget.fraction);
  var _page = 0;
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.children.length;
    if (n == 1) return SizedBox(height: widget.height, child: widget.children.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: widget.height,
          child: PageView(
            controller: _ctrl,
            padEnds: false,
            clipBehavior: Clip.none,
            onPageChanged: (i) => setState(() => _page = i),
            children: [for (final c in widget.children) Padding(padding: const EdgeInsets.only(right: 10), child: c)],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < n; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _page ? Ex.ink : const Color(0xFFD5D9E2), borderRadius: BorderRadius.circular(99)),
              ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.t});
  final Stat t;
  @override
  Widget build(BuildContext context) {
    final tone = t.tint == Tint.muted ? Tint.ink : t.tint;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: kCardBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: t.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        t.value,
                        maxLines: 1,
                        style: Ex.heading(size: 30, weight: FontWeight.w800, color: t.tint == Tint.muted ? Ex.ink : t.tint.fg),
                      ),
                    ),
                  ),
                  if (t.ring != null) Ring(value: t.ring!, color: tone.fg),
                ],
              ),
              if (t.note != null) ...[
                const SizedBox(height: 4),
                Text(
                  t.note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ex.text(size: 12.5, color: kMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small progress ring that sweeps in, with the percentage in the middle.
class Ring extends StatelessWidget {
  const Ring({super.key, required this.value, required this.color, this.size = 48});
  final double value;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1)),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(v, color),
        child: Center(
          child: Text(
            '${(v * 100).round()}%',
            style: Ex.text(size: 11, weight: FontWeight.w700, color: Ex.ink),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.color);
  final double v;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final r = Offset.zero & size;
    final rect = r.deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFEEF0F4);
    canvas.drawArc(rect, 0, 6.2832, false, track);
    if (v <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -1.5708, 6.2832 * v, false, p);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

class _KidCard extends StatelessWidget {
  const _KidCard({required this.k, required this.s});
  final KidGlance k;
  final SchoolCtx s;
  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value, {Color? color}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Ex.text(size: 12, color: kMuted)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: Ex.heading(size: 17, weight: FontWeight.w700, color: color ?? Ex.ink),
              ),
            ),
          ],
        ),
      ),
    );
    final last = k.last;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: kCardBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => children.openChild(context, k.kid.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StudentPhoto(student: k.kid.id, name: k.kid.name, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k.kid.first,
                          style: Ex.text(size: 15.5, weight: FontWeight.w600, color: Ex.ink),
                        ),
                        Text(s.access.online ? plural(takingOf(s.db, k.kid.id).length, 'subject') : k.kid.cls, style: Ex.text(size: 12.5, color: kMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (s.access.online)
                    stat('Next lesson', whenShort(studentLessons(s.db, k.kid.id, limit: 1).firstOrNull))
                  else
                    stat('Attendance', '${k.att.pct}%', color: k.att.absent == 0 ? Tint.teal.fg : null),
                  stat('Fees', k.balance == 0 ? 'Paid' : cashShort(s, k.balance), color: k.balance > 0 ? Tint.red.fg : Tint.teal.fg),
                  stat('Latest mark', last == null ? '—' : '${last.score}/${last.marks}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

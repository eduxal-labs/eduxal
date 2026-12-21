// Home "at a glance": a few live numbers picked from what this person is at the school. A parent
// sees each child (attendance, fees, latest mark); a teacher their day and marking; an owner or
// office staff the school's numbers (students, present today, fees, sick bay, incidents). Roles
// combine: an owner who teaches and has children sees all three, most personal first.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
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
  'students', 'placements', 'guardians', 'attendance', 'registers', 'invoices', 'payments', 'settlements', 'items', 'waivers',
  'answers', 'attempts', 'assessments', 'visits', 'incidents', 'slots', 'periods', 'timetables', 'staff', 'memberships', 'streams', 'terms',
};

class KidGlance {
  KidGlance(this.kid, this.att, this.balance, this.last);
  final Kid kid;
  final Attendance att;
  final int balance;
  final Work? last;
}

class Glance {
  Glance({required this.kids, required this.tiles});
  final List<KidGlance> kids;
  final List<TileData> tiles;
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
  final tiles = <TileData>[];
  final now = DateTime.now();

  // teaching: the day and the marking
  if (a.hasClasses) {
    final day = myDay(db, a.teaching.map((t) => t.allocation).toSet());
    final mins = now.hour * 60 + now.minute;
    final next = day.where((l) => l.ends > mins).firstOrNull;
    tiles.add(TileData(
      'Lessons today',
      '${day.length}',
      note: day.isEmpty ? 'No lessons today' : next == null ? 'All done for today' : '${next.starts <= mins ? 'Now' : 'Next'}: ${next.title} ${hm(next.starts)}',
      tint: Tint.muted,
      onTap: () => open('classes'),
    ));
    final unsure = cls.works(db, a).fold<int>(0, (n, w) => n + w.unsure);
    tiles.add(TileData('To review', '$unsure', note: unsure == 0 ? 'No marks waiting' : 'Marks the AI was unsure about', tint: unsure > 0 ? Tint.amber : Tint.muted, onTap: () => open('classes')));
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
    tiles.add(TileData(
      'Students',
      '$n',
      note: inRegistered == 0 ? 'No registers yet today' : '${((inRegistered - absent).clamp(0, inRegistered) * 100 / inRegistered).round()}% present today',
      onTap: () => open('students'),
    ));
  }
  if (areas.contains('fees')) {
    final f = FeesData(db);
    final pct = f.billed == 0 ? 0 : (f.collected * 100 / f.billed).round();
    tiles.add(TileData('Fees collected', cashShort(s, f.collected), note: f.billed == 0 ? 'Nothing billed yet' : '$pct% of ${cashShort(s, f.billed)}', tint: Tint.teal, onTap: () => open('fees')));
    tiles.add(TileData('Outstanding', cashShort(s, f.outstanding), note: plural(f.owingStudents, 'student'), tint: f.outstanding > 0 ? Tint.amber : Tint.muted, onTap: () => open('fees')));
  }
  if (areas.contains('health')) {
    final bay = db.count('SELECT count(*) FROM visits WHERE outcome = 3');
    tiles.add(TileData('Sick bay', '$bay', note: bay == 0 ? 'Nobody resting now' : 'Resting now', tint: bay > 0 ? Tint.red : Tint.muted, onTap: () => open('health')));
  }
  if (areas.contains('discipline')) {
    final open0 = db.count('SELECT count(DISTINCT event) FROM incidents WHERE status = 0 AND action IS NULL');
    tiles.add(TileData('Incidents', '$open0', note: open0 == 0 ? 'Nothing to decide' : 'Waiting for a decision', tint: open0 > 0 ? Tint.red : Tint.muted, onTap: () => open('discipline')));
  }
  if (areas.contains('people') && tiles.length < 6) {
    final staff = db.count('SELECT count(*) FROM staff st LEFT JOIN memberships m ON m.user = st.user WHERE m.status IS NULL OR m.status = 1');
    tiles.add(TileData('Staff', '$staff', note: 'At ${s.name}', onTap: () => open('people')));
  }
  // an even number of tiles reads as a tidy grid on phones
  final keep = tiles.length > 6 ? 6 : tiles.length;
  return Glance(kids: kids, tiles: tiles.take(keep.isOdd && keep > 1 ? keep - 1 : keep).toList());
}

/// The home's top block: each child, then the number tiles.
class GlanceView extends StatelessWidget {
  const GlanceView({super.key, required this.glance});
  final Glance glance;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final k in glance.kids) ...[_KidCard(k: k, s: s), const SizedBox(height: 10)],
        if (glance.tiles.isNotEmpty) Tiles(glance.tiles),
      ],
    );
  }
}

class _KidCard extends StatelessWidget {
  const _KidCard({required this.k, required this.s});
  final KidGlance k;
  final SchoolCtx s;
  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value, {Color? color}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Ex.text(size: 12, color: kMuted)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1, style: Ex.heading(size: 17, weight: FontWeight.w700, color: color ?? Ex.ink)),
          ),
        ],
      ),
    );
    final last = k.last;
    return Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(side: const BorderSide(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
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
                        Text(k.kid.first, style: Ex.text(size: 15.5, weight: FontWeight.w600, color: Ex.ink)),
                        Text(k.kid.cls, style: Ex.text(size: 12.5, color: kMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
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


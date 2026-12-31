// Office: an overview, then only the areas the user holds (fixed order). Phone: 3 by 3 grid of area
// buttons with red counts, then recent activity. Desktop: area cards with details, recent activity in
// the rail; areas also appear under Office in the sidebar. A user holding exactly one area gets that
// area directly as the tab (Fees, Health, Discipline …).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/shell.dart';
import 'care_charges.dart';
import 'office_discipline.dart';
import 'records.dart' show recordKeys, recordSummary;
import 'office_exams.dart';
import 'office_fees.dart';
import 'office_health.dart';
import 'office_notices.dart';
import 'office_people.dart';
import 'office_roles.dart';
import 'notices_tab.dart';
import 'people_tabs.dart';
import 'roles_tab.dart' show RolesPlace;
import 'office_students.dart';
import 'office_terms.dart';

/// Each area's page and its one-line summary for the overview (count = things needing action).
class AreaSummary {
  const AreaSummary(this.meta, [this.count = 0]);
  final String meta;
  final int count;
}

Widget areaPage(String key) => switch (key) {
  'people' => const PeoplePlace(),
  'roles' => const RolesPlace(),
  'students' => const StudentsArea(),
  'terms' => const TermsArea(),
  'exams' => const ExamsArea(),
  'fees' => const FeesArea(),
  'notices' => const NoticesPlace(),
  'health' => const HealthArea(),
  'discipline' => const DisciplineArea(),
  'charges' => const ChargesArea(),
  _ => const SizedBox.shrink(),
};

AreaSummary areaSummary(SchoolCtx s, String key) => switch (key) {
  'people' => peopleSummary(s),
  'roles' => rolesSummary(s),
  'students' => studentsSummary(s),
  'terms' => termsSummary(s),
  'exams' => examsSummary(s),
  'fees' => feesSummary(s),
  'notices' => noticesSummary(s),
  'health' => healthSummary(s),
  'discipline' => disciplineSummary(s),
  'charges' => chargesSummary(s),
  'admin' => AreaSummary('', s.access.officeAreas.any((x) => x.key == 'health') || s.access.officeAreas.any((x) => x.key == 'discipline') ? healthSummary(s).count + disciplineSummary(s).count : 0),
  _ => recordKeys.contains(key) ? recordSummary(s, key) : const AreaSummary(''),
};

class OfficeScreen extends StatelessWidget {
  const OfficeScreen({super.key, this.openArea});
  final String? openArea;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    // Fees moved to Finance
    final areas = [for (final a in s.access.officeAreas) if (a.key != 'fees') a];
    if (openArea != null) return areaPage(openArea!);
    if (areas.length == 1) return areaPage(areas.first.key);
    return SchoolWatch<List<(Area, AreaSummary)>>(
      tables: const {},
      query: (db, s) => [for (final a in areas) (a, areaSummary(s, a.key))],
      builder: (context, list) {
        final wide = isWide(context);
        final activity = RecentActivity(limit: wide ? 8 : 5);
        return SectionPage(
          rail: wide ? [activity] : const [],
          children: [
            const Heading('Office', quiet: true),
            const SizedBox(height: 18),
            if (!wide) ...[
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1,
                children: [for (final (a, sum) in list) _AreaButton(area: a, summary: sum, onTap: () => s.openSection(a.key))],
              ),
              activity,
            ] else
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final (a, sum) in list)
                    SizedBox(width: 270, child: _AreaCard(area: a, summary: sum, onTap: () => s.openSection(a.key))),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _AreaButton extends StatelessWidget {
  const _AreaButton({required this.area, required this.summary, required this.onTap});
  final Area area;
  final AreaSummary summary;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Ex.white,
    shape: RoundedRectangleBorder(side: const BorderSide(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(areaIcon(area.key), size: 26, color: Ex.ink),
                  const SizedBox(height: 8),
                  Text(area.title, textAlign: TextAlign.center, style: Ex.text(size: 13, weight: FontWeight.w600, height: 1.2), maxLines: 2),
                ],
              ),
            ),
          ),
          if (summary.count > 0)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(color: Ex.red, borderRadius: BorderRadius.circular(Rad.badge)),
                child: Text('${summary.count}', style: Ex.text(size: 12, weight: FontWeight.w700, color: Colors.white)),
              ),
            ),
        ],
      ),
    ),
  );
}

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.area, required this.summary, required this.onTap});
  final Area area;
  final AreaSummary summary;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Ex.white,
    shape: RoundedRectangleBorder(side: const BorderSide(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Tint.ink.bg, borderRadius: BorderRadius.circular(12)),
              child: Icon(areaIcon(area.key), color: Ex.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(area.title, style: Ex.text(size: 15, weight: FontWeight.w700)),
                  Text(summary.meta, style: Ex.text(size: 13, color: kMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (summary.count > 0) Pill('${summary.count}', tint: Tint.red),
          ],
        ),
      ),
    ),
  );
}

/// Latest audit-like activity the device can see: payments, visits, incidents, invites.
class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key, this.limit = 6});
  final int limit;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<(int, String, String)>>(
    tables: const {'payments', 'visits', 'incidents', 'memberships', 'students'},
    query: (db, s) {
      final out = <(int, String, String)>[];
      for (final p in db.select('SELECT p.amount, p.paid, st.name FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.status != 2 ORDER BY p.paid DESC LIMIT ?', [limit])) {
        out.add(((p['paid'] as int?) ?? 0, 'Payment received', '${s.cash(p['amount'] as int?)} · ${(p['name'] as String?) ?? 'a student'}'));
      }
      for (final v in db.select('SELECT v.time, v.complaint, st.name FROM visits v JOIN students st ON st.id = v.student ORDER BY v.time DESC LIMIT ?', [limit])) {
        out.add(((v['time'] as int?) ?? 0, 'Sick-bay visit', '${v['name']} · ${v['complaint'] ?? ''}'));
      }
      for (final i in db.select('SELECT i.created, i.description, st.name FROM incidents i JOIN students st ON st.id = i.student ORDER BY i.created DESC LIMIT ?', [limit])) {
        out.add(((i['created'] as int?) ?? 0, 'Incident reported', '${i['name']} · ${i['description'] ?? ''}'));
      }
      out.sort((a, b) => b.$1.compareTo(a.$1));
      return out.take(limit).toList();
    },
    builder: (context, rows) => Group(
      title: 'Recent activity',
      top: isWide(context) ? 0 : 22,
      empty: 'Nothing yet.',
      children: [for (final r in rows) Item(icon: Icons.history, tint: Tint.muted, title: r.$2, meta: '${r.$3} · ${ago(r.$1)}')],
    ),
  );
}

/// One student (staff view): implemented in office_students.dart.
void openStudent(BuildContext context, String student) => openStudentPage(context, student);

/// One staff member: implemented in office_people.dart.
void openPerson(BuildContext context, String user) => openPersonPage(context, user);

/// START screens for Office (e.g. sunrise/office/invite).
void dev(BuildContext c, SchoolCtx s, String key) {
  devPeople(c, s, key);
  devRoles(c, s, key);
  devStudents(c, s, key);
  devTerms(c, s, key);
  devExams(c, s, key);
  devFees(c, s, key);
  devNotices(c, s, key);
  devHealth(c, s, key);
  devDiscipline(c, s, key);
}
